import '../../shared/widgets/page_header.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/status_chip.dart';
import 'insight_models.dart';
import 'insight_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  final List<InsightListItem> _items = [];
  String _period = 'all';
  String? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  bool _loadingMore = false;
  bool _requesting = false;
  String? _error;
  String? _statusMessage;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load(reset: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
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
        await ref.read(authControllerProvider.notifier).logout();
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
      final now = DateTime.now();
      range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: now,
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

    try {
      final accepted = await ref
          .read(insightRepositoryProvider)
          .request(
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
      await _pollJob(accepted.jobId);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _requesting = false;
        _statusMessage = error.userMessage;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _requesting = false;
          _statusMessage = 'Tidak bisa membuat insight.';
        });
      }
    }
  }

  Future<void> _pollJob(String jobId) async {
    final repository = ref.read(insightRepositoryProvider);
    for (var attempt = 0; attempt < 60; attempt++) {
      if (!mounted) {
        return;
      }
      try {
        final job = await repository.job(jobId);
        if (!mounted) {
          return;
        }
        if (job.status == 'completed') {
          setState(() {
            _requesting = false;
            _statusMessage = null;
          });
          await _load(reset: true);
          if (!mounted) {
            return;
          }
          if (job.outcome == 'insight_created' && job.insightId != null) {
            await context.push('/insights/${job.insightId}');
          } else {
            setState(() {
              _statusMessage = switch (job.outcome) {
                'budget_exhausted' => 'Kuota AI untuk periode ini sudah habis. Coba lagi setelah kuota direset.',
                'insufficient_evidence' => 'Belum ada cukup konteks untuk insight pada periode ini. Pastikan akses konteks pribadi aktif, tambahkan beberapa jurnal, atau pilih periode Semua.',
                _ => 'Belum ada cukup konteks untuk insight.',
              };
            });
          }
          return;
        }
        if (job.status == 'failed') {
          setState(() {
            _requesting = false;
            _statusMessage = 'Insight gagal dibuat. Coba lagi.';
          });
          return;
        }
        await Future<void>.delayed(
          Duration(seconds: job.retryAfterSeconds.clamp(1, 5)),
        );
      } on ApiException catch (error) {
        if (!mounted) {
          return;
        }
        setState(() {
          _requesting = false;
          _statusMessage = error.userMessage;
        });
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    if (mounted) {
      setState(() {
        _requesting = false;
        _statusMessage = 'Insight masih diproses. Muat ulang sebentar lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: 'Insight',
            actions: [
              IconButton(
                tooltip: 'Jadwal insight',
                onPressed: () => context.push('/insights/schedule'),
                icon: const Icon(AppIcons.notification),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pola yang muncul dari tulisanmu sendiri.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.onPrimaryMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      disabledBackgroundColor: AppColors.primaryContainer,
                      disabledForegroundColor: AppColors.primaryDeep,
                    ),
                    onPressed: _requesting ? null : _createInsight,
                    icon: const Icon(AppIcons.sparkle, size: 18),
                    label: Text(_requesting ? 'Memproses...' : 'Buat insight'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(reset: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  const OfflineNotice(
                    feature: 'Insight',
                    message: 'Insight tersimpan tetap bisa dibaca. Membuat insight baru memerlukan koneksi.',
                  ),
                  const SizedBox(height: 4),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: 12),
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
                              style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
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
                          onSelected: (_) {
                            setState(() => _period = option.$1);
                            _load(reset: true);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 60),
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
                        padding: const EdgeInsets.only(bottom: 12),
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted),
            ),
          ],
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
      'strong' => 'Kuat',
      'moderate' => 'Sedang',
      _ => 'Terbatas',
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
                icon: AppIcons.insightsSelected,
              ),
              const Spacer(),
              Text(
                DateFormat('d MMM yyyy', 'id_ID').format(item.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            item.summary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(AppIcons.link, size: 14, color: AppColors.muted),
              const SizedBox(width: 4),
              Text(
                '${item.evidenceCount} sumber',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              const Spacer(),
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
