import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import '../themes/theme_models.dart';
import '../themes/theme_widgets.dart';
import '../privacy/consent.dart';
import '../timeline/timeline_screen.dart';
import '../trackers/tracker_list_screen.dart';
import 'insight_models.dart';
import 'insights_controller.dart';

/// The Pola tab: what keeps coming back, the life line, and the habits.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  static const _themesShown = 5;

  /// Only how much of the theme list is open; everything else is in
  /// [insightsProvider].
  bool _allThemes = false;

  _Section _section = _Section.themes;

  InsightsController get _controller => ref.read(insightsProvider.notifier);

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

    final result = await _controller.request(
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
    switch (result) {
      case InsightCreated(:final insightId):
        await context.push('/insights/$insightId');
      case InsightNeedsConsent():
        final saved = await askConsent(context, ref);
        if (saved != null && mounted) {
          _controller.saved();
        }
      case InsightNotCreated():
        break;
    }
  }

  Future<void> _openTheme(ThemeSummary theme, int colour) async {
    await context.push('/themes/${theme.id}?color=$colour');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state =
        ref.watch(insightsProvider).value ?? const InsightsState(loading: true);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: 'Pola',
            actions: [
              switch (_section) {
                _Section.themes => SoftIconButton(
                  icon: AppIcons.notification,
                  tooltip: 'Jadwal insight',
                  onPressed: () => context.push('/insights/schedule'),
                ),
                _Section.life => SoftIconButton(
                  icon: AppIcons.plus,
                  tooltip: 'Tambah momen',
                  onPressed: () => const TimelineScreen().edit(context, ref),
                ),
                _Section.habits => SoftIconButton(
                  icon: AppIcons.plus,
                  tooltip: 'Buat pelacak',
                  onPressed: () => context.push('/trackers/new'),
                ),
              },
            ],
          ),
          _SectionPicker(
            selected: _section,
            onSelected: (section) => setState(() => _section = section),
          ),
          if (_section == _Section.life)
            const Expanded(child: TimelineScreen(embedded: true)),
          if (_section == _Section.habits) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: _stepsCard(theme),
            ),
            const Expanded(child: TrackerListScreen(embedded: true)),
          ],
          if (_section == _Section.themes)
            Expanded(
              child: RefreshIndicator(
                onRefresh: _controller.refresh,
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
                    ..._themeSection(theme, state.overview),
                    SectionTitle(
                      'Insight',
                      action: state.requesting
                          ? 'Memproses...'
                          : 'Buat insight',
                      onAction: state.requesting ? null : _createInsight,
                    ),
                    if (state.statusMessage != null) ...[
                      SoftCard(
                        padding: const EdgeInsets.all(14),
                        color: AppColors.accentSoft,
                        child: Row(
                          children: [
                            if (state.requesting)
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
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
                                state.statusMessage!,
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
                            selected: state.period == option.$1,
                            showCheckmark: false,
                            onSelected: (_) =>
                                _controller.reload(period: option.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (state.loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (state.error != null && state.items.isEmpty)
                      EmptyState(
                        icon: AppIcons.cloudOff,
                        title: 'Tidak bisa memuat insight',
                        message: state.error!,
                        action: OutlinedButton(
                          onPressed: _controller.reload,
                          child: const Text('Coba lagi'),
                        ),
                      )
                    else if (state.items.isEmpty)
                      EmptyState(
                        icon: AppIcons.sparkle,
                        title: 'Belum ada insight',
                        message:
                            'Insight butuh minimal dua tulisan. Sambil menunggu, '
                            'ceritakan satu hal ke Companion.',
                        action: OutlinedButton(
                          onPressed: () => context.go('/companion'),
                          child: const Text('Ceritakan satu hal'),
                        ),
                      )
                    else
                      for (final item in state.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _InsightCard(
                            item: item,
                            onTap: () async {
                              await context.push('/insights/${item.id}');
                              await _controller.reload();
                            },
                          ),
                        ),
                    if (state.hasMore && !state.loading)
                      Center(
                        child: TextButton(
                          onPressed: state.loadingMore
                              ? null
                              : _controller.loadMore,
                          child: Text(
                            state.loadingMore
                                ? 'Memuat...'
                                : 'Muat lebih banyak',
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

  /// What the person is trying now, above the habits they follow.
  Widget _stepsCard(ThemeData theme) => SoftCard(
    onTap: () => context.push('/steps'),
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Langkahku', style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                'Hal kecil yang sedang kamu coba',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const Icon(AppIcons.arrowRight, size: 18),
      ],
    ),
  );

  List<Widget> _themeSection(ThemeData theme, ThemeOverview? overview) {
    if (overview == null) return const [];
    final window = ThemeWindow(DateTime.now());
    final themes = overview.themes;
    final shown = _allThemes ? themes : themes.take(_themesShown).toList();
    return [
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

enum _Section {
  themes('Tema'),
  life('Hidup'),
  habits('Kebiasaan');

  const _Section(this.label);

  final String label;
}

class _SectionPicker extends StatelessWidget {
  const _SectionPicker({required this.selected, required this.onSelected});

  final _Section selected;
  final ValueChanged<_Section> onSelected;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
      child: Material(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            children: [
              for (final section in _Section.values)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: section == selected,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => onSelected(section),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: section == selected ? AppColors.deep : null,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          section.label,
                          style: style?.copyWith(
                            color: section == selected
                                ? Colors.white
                                : AppColors.primaryDeep,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
