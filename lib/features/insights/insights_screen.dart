import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import '../journal/journal_revision.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import '../themes/theme_widgets.dart';
import '../privacy/consent.dart';
import 'insight_models.dart';
import 'insight_repository.dart';
import 'insight_wait.dart';

/// The Pola tab: every theme with its days, then the insights.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  static const _themesShown = 5;

  final List<InsightListItem> _items = [];
  String _period = 'all';
  String? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  bool _loadingMore = false;
  bool _requesting = false;
  String? _error;
  String? _statusMessage;

  /// Null where themes are not available, which hides that part.
  ThemeOverview? _overview;
  bool _allThemes = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _load(reset: true);
      _loadThemes();
    });
  }

  Future<void> _refresh() async {
    await Future.wait([_load(reset: true), _loadThemes()]);
  }

  Future<void> _loadThemes() async {
    ThemeOverview? overview;
    try {
      overview = await ref.read(themeRepositoryProvider).overview();
    } catch (_) {}
    if (mounted) {
      setState(() => _overview = overview?.supported == true ? overview : null);
    }
  }

  Future<void> _load({required bool reset}) async {
    if (_loading || _loadingMore) {
      return;
    }
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final page = await ref
          .read(insightRepositoryProvider)
          .list(period: _period, cursor: reset ? null : _cursor);
      if (!mounted) {
        return;
      }
      setState(() {
        if (reset) {
          _items
            ..clear()
            ..addAll(page.items);
        } else {
          _items.addAll(page.items);
        }
        _cursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa memuat insight.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _createInsight() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Buat insight'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'weekly'),
            child: const _PeriodOption(
              title: 'Mingguan',
              subtitle: 'Tujuh hari terakhir',
              icon: AppIcons.list,
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'monthly'),
            child: const _PeriodOption(
              title: 'Bulanan',
              subtitle: 'Bulan berjalan',
              icon: AppIcons.calendar,
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'custom'),
            child: const _PeriodOption(
              title: 'Rentang khusus',
              subtitle: 'Pilih tanggal mulai dan akhir',
              icon: AppIcons.calendar,
            ),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) {
      return;
    }

    DateTimeRange? range;
    if (choice == 'custom') {
      range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        helpText: 'Pilih rentang insight',
        saveText: 'Buat',
      );
      if (range == null || !mounted) {
        return;
      }
    }

    setState(() {
      _requesting = true;
      _statusMessage = 'Menyiapkan insight...';
    });

    String? message;
    var needsConsent = false;
    try {
      final repository = ref.read(insightRepositoryProvider);
      final accepted = await repository.request(
        period: choice,
        startDate: range == null
            ? null
            : DateFormat('yyyy-MM-dd').format(range.start),
        endDate: range == null
            ? null
            : DateFormat('yyyy-MM-dd').format(range.end),
      );
      if (!mounted) {
        return;
      }
      setState(() => _statusMessage = 'Insight sedang diproses...');
      final job = await finishInsightJob(
        repository,
        accepted.jobId,
        stop: () => !mounted,
      );
      if (!mounted) {
        return;
      }
      if (job == null) {
        message = 'Insight masih diproses. Muat ulang sebentar lagi.';
      } else if (job.status == 'completed') {
        await _load(reset: true);
        if (!mounted) {
          return;
        }
        if (job.outcome == 'insight_created' && job.insightId != null) {
          setState(() => _statusMessage = null);
          await context.push('/insights/${job.insightId}');
        } else {
          message = insightOutcomeMessage(job);
        }
      } else {
        message = insightOutcomeMessage(job);
      }
    } on ApiException catch (error) {
      message = error.userMessage;
      needsConsent = error.isConsentRequired;
    } catch (_) {
      message = 'Tidak bisa membuat insight.';
    }
    if (mounted) {
      setState(() {
        _requesting = false;
        _statusMessage = message;
      });
      if (needsConsent) {
        final saved = await askConsent(context, ref);
        if (saved != null && mounted) {
          setState(() => _statusMessage = 'Tersimpan. Minta insight lagi.');
        }
      }
    }
  }

  Future<void> _openTheme(ThemeSummary theme, int colour) async {
    await context.push('/themes/${theme.id}?color=$colour');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ref.listen(journalRevisionProvider, (_, _) => _loadThemes());
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: 'Pola',
            actions: [
              SoftIconButton(
                icon: AppIcons.notification,
                tooltip: 'Jadwal insight',
                onPressed: () => context.push('/insights/schedule'),
              ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  18,
                  4,
                  18,
                  MediaQuery.paddingOf(context).bottom + 16,
                ),
                children: [
                  const OfflineNotice(
                    feature: 'Insight',
                    message: 'Insight tersimpan tetap bisa dibaca. Membuat insight baru memerlukan koneksi.',
                  ),
                  ..._themeSection(theme),
                  SectionTitle(
                    'Insight',
                    action: _requesting ? 'Memproses...' : 'Buat insight',
                    onAction: _requesting ? null : _createInsight,
                  ),
                  if (_statusMessage != null) ...[
                    SoftCard(
                      padding: const EdgeInsets.all(14),
                      color: AppColors.accentSoft,
                      child: Row(
                        children: [
                          if (_requesting)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            const Icon(
                              AppIcons.info,
                              size: 18,
                              color: AppColors.warning,
                            ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _statusMessage!,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final option in const [
                        ('all', 'Semua'),
                        ('weekly', 'Mingguan'),
                        ('monthly', 'Bulanan'),
                      ])
                        ChoiceChip(
                          label: Text(option.$2),
                          selected: _period == option.$1,
                          showCheckmark: false,
                          onSelected: (_) {
                            setState(() => _period = option.$1);
                            _load(reset: true);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    EmptyState(
                      icon: AppIcons.cloudOff,
                      title: 'Tidak bisa memuat insight',
                      message: _error!,
                      action: OutlinedButton(
                        onPressed: () => _load(reset: true),
                        child: const Text('Coba lagi'),
                      ),
                    )
                  else if (_items.isEmpty)
                    const EmptyState(
                      icon: AppIcons.sparkle,
                      title: 'Belum ada insight',
                      message: 'Setelah beberapa jurnal, minta SELA merangkum pola yang muncul.',
                    )
                  else
                    for (final item in _items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _InsightCard(
                          item: item,
                          onTap: () async {
                            await context.push('/insights/${item.id}');
                            await _load(reset: true);
                          },
                        ),
                      ),
                  if (_hasMore && !_loading)
                    Center(
                      child: TextButton(
                        onPressed: _loadingMore
                            ? null
                            : () => _load(reset: false),
                        child: Text(
                          _loadingMore ? 'Memuat...' : 'Muat lebih banyak',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _themeSection(ThemeData theme) {
    final overview = _overview;
    if (overview == null) return const [];
    final window = ThemeWindow(DateTime.now());
    final themes = overview.themes;
    final shown = _allThemes ? themes : themes.take(_themesShown).toList();
    return [
      const SectionTitle('Tema'),
      const SizedBox(height: 8),
      if (themes.isEmpty)
        SoftCard(
          child: Text(
            'Belum ada tema. Beri topik di salah satu tulisanmu, atau izinkan '
            'AI membaca temanya lewat Privasi.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      for (var i = 0; i < shown.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SoftCard(
            onTap: () => _openTheme(shown[i], i),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        shown[i].name,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      '${shown[i].entryCount} tulisan',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ThemeStrip(
                  marks: shown[i].entries,
                  window: window,
                  hue: ThemeHue.at(i),
                ),
              ],
            ),
          ),
        ),
      if (themes.isNotEmpty)
        Row(
          children: [
            Expanded(
              child: Text(
                'Kotak: 4 minggu terakhir. Ketuk tema untuk membetulkannya.',
                style: theme.textTheme.labelSmall,
              ),
            ),
            if (themes.length > _themesShown)
              TextButton(
                onPressed: () => setState(() => _allThemes = !_allThemes),
                child: Text(
                  _allThemes ? 'Ringkas' : 'Semua (${themes.length})',
                ),
              ),
          ],
        ),
      const SizedBox(height: 12),
    ];
  }
}

class _PeriodOption extends StatelessWidget {
  const _PeriodOption({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.item, required this.onTap});

  final InsightListItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = switch (item.confidenceLabel) {
      'strong' => 'Keyakinan kuat',
      'moderate' => 'Keyakinan sedang',
      _ => 'Keyakinan terbatas',
    };
    final color = switch (item.confidenceLabel) {
      'strong' => AppColors.success,
      'moderate' => AppColors.primary,
      _ => AppColors.warning,
    };
    return SoftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(
                label: label,
                color: color,
                background: color.withValues(alpha: 0.12),
              ),
              const Spacer(),
              Text(
                DateFormat('d MMM', 'id_ID').format(item.createdAt),
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            item.summary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            children: [
              Text(
                '${item.evidenceCount} sumber',
                style: theme.textTheme.labelSmall,
              ),
              Text(
                _directionLabel(item.suggestedDirection),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _directionLabel(String value) {
    return switch (value) {
      'improve' => 'Perbaiki',
      'maintain' => 'Jaga',
      _ => 'Terima',
    };
  }
}
