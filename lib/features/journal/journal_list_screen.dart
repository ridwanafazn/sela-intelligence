import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../core/device/device_store.dart';
import '../../core/offline/local_store_provider.dart';
import '../../core/providers.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_mark.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../themes/home_pattern.dart';
import '../themes/theme_models.dart';
import '../privacy/consent_card.dart';
import 'journal_list_controller.dart';
import 'home_themes_controller.dart';
import 'journal_models.dart';
import 'journal_revision.dart';
import 'sync_controller.dart';
import 'widgets_home.dart';
import '../steps/step_card.dart';
import '../steps/step_controller.dart';

class JournalListScreen extends ConsumerStatefulWidget {
  const JournalListScreen({super.key});

  @override
  ConsumerState<JournalListScreen> createState() => _JournalListScreenState();
}

class _JournalListScreenState extends ConsumerState<JournalListScreen> {
  /// Entries on one page of the list.
  static const _pageSize = 5;
  int _page = 0;

  // The entries and their paging belong to journalListProvider; build watches
  // it, and these read the same value.
  AsyncValue<JournalListState> get _list => ref.read(journalListProvider);
  List<JournalEntry> get _items => _list.value?.items ?? const [];
  bool get _hasMore => _list.value?.hasMore ?? true;
  bool get _loading => _list.isLoading || (_list.value?.reloading ?? false);
  String? get _error {
    final list = _list;
    if (list.hasError && !list.hasValue) {
      final error = list.error;
      return error is ApiException
          ? error.userMessage
          : 'Tidak bisa memuat jurnal.';
    }
    return list.value?.error;
  }

  Future<void> _reloadList() => ref.read(journalListProvider.notifier).reload();

  HomeThemesController get _themes => ref.read(homeThemesProvider.notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _themes.load();
      _openPasteIfAsked();
    });
  }

  /// Set on the welcome screen by someone who came with old writing.
  Future<void> _openPasteIfAsked() async {
    try {
      final device = ref.read(deviceStoreProvider);
      if (await device.read(DeviceStore.startWithPasteKey) == null) return;
      await device.delete(DeviceStore.startWithPasteKey);
      if (mounted) await context.push('/journal/paste');
    } catch (_) {}
  }

  /// Turns to the next page, reading more from the server when this one is
  /// the last of what is here.
  Future<void> _nextPage(int from) async {
    if ((from + 1) * _pageSize >= _items.length && _hasMore) {
      await ref.read(journalListProvider.notifier).loadMore();
    }
    if (mounted && (from + 1) * _pageSize < _items.length) {
      setState(() => _page = from + 1);
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_reloadList(), _themes.load()]);
  }

  Future<void> _refreshAfterChange() async {
    await _refresh();
    _themes.follow();
  }

  Future<void> _allowThemes() async {
    final messenger = ScaffoldMessenger.of(context);
    final message = await _themes.allow();
    if (message.isNotEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// "Own topics" closes the question and opens the newest entry, where topics
  /// are added.
  Future<void> _addOwnTopics() async {
    await _themes.dismissAsk();
    if (!mounted) return;
    final entry = _items.where((item) => !item.isDraft).firstOrNull;
    if (entry != null) {
      await _openDetail(entry);
    }
  }

  Future<void> _openEditor() async {
    await context.push('/journal/new');
  }

  Future<void> _openDetail(JournalEntry entry) async {
    await context.push('/journal/${entry.id}');
  }

  Future<void> _openTheme(ThemeSummary theme, int colour) async {
    await context.push('/themes/${theme.id}?color=$colour');
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) {
      return 'Pagi';
    }
    if (hour < 15) {
      return 'Siang';
    }
    if (hour < 18) {
      return 'Sore';
    }
    return 'Malam';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sync = ref.watch(syncControllerProvider);
    ref.watch(journalListProvider);
    ref.listen(syncControllerProvider, (previous, next) {
      if (previous?.syncing == true &&
          !next.syncing &&
          next.pending == 0 &&
          next.error == null) {
        _refresh();
      }
    });
    ref.listen(journalRevisionProvider, (_, _) => _refreshAfterChange());

    final themes = ref.watch(homeThemesProvider);
    final overview = themes.overview;
    final privacy = themes.privacy;
    final draft = _items.where((entry) => entry.isDraft).firstOrNull;
    // One question at a time; a failed load simply shows nothing here.
    final due = ref
        .watch(stepsProvider)
        .value
        ?.where((step) => step.isOpen && step.due)
        .firstOrNull;
    final young = overview != null && overview.journalCount < patternThreshold;
    final ready = overview != null && HomePattern.ready(overview);
    final canAsk =
        overview != null &&
        overview.journalCount > 0 &&
        !themes.askDismissed &&
        privacy?.themeExtractionEnabled == false &&
        privacy?.aiContextMode != 'none';

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
                  sliver: SliverList.list(
                    children: [
                      _buildTopRow(theme),
                      const SizedBox(height: 4),
                      AccentHeading(
                        ready
                            ? 'Yang *sering kembali*\ndi tulisanmu'
                            : young
                            ? 'Tulis dulu.\nSisanya *menyusul*.'
                            : 'Apa yang\n*kembali* lagi?',
                      ),
                      const SizedBox(height: 14),
                      if (sync.offlineEnabled) _buildSyncBanner(theme, sync),
                      if (overview != null) ...[
                        HomePattern(
                          overview: overview,
                          window: themes.window,
                          writtenDays: [
                            for (final entry in _items)
                              if (!entry.isDraft)
                                ThemeMark(
                                  journalId: entry.id,
                                  date: entryDay(entry),
                                ),
                          ],
                          readByAi: privacy?.themeExtractionEnabled == true,
                          onTheme: _openTheme,
                          onFix: () => context.go('/insights'),
                          consent: canAsk
                              ? ThemeConsentCard(
                                  busy: themes.allowing,
                                  onAllow: _allowThemes,
                                  onManual: _addOwnTopics,
                                )
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (young) ...[
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 50),
                          ),
                          iconAlignment: IconAlignment.end,
                          onPressed: () => context.go('/companion'),
                          icon: const Icon(AppIcons.arrowRight, size: 18),
                          label: const Text('Ceritakan satu hal ke SELA'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 50),
                          ),
                          iconAlignment: IconAlignment.end,
                          onPressed: () => context.push('/journal/paste'),
                          icon: const Icon(AppIcons.arrowRight, size: 18),
                          label: const Text('Tempel tulisan lamamu'),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const ConsentCard(),
                      if (due != null) ...[
                        StepCard(
                          key: ValueKey(due.id),
                          step: due,
                          asking: true,
                        ),
                        const SizedBox(height: 10),
                      ],
                      _buildAsk(theme),
                      if (draft != null) ...[
                        const SizedBox(height: 10),
                        _buildDraft(theme, draft),
                      ],
                      const SizedBox(height: 8),
                      const SectionTitle('Tulisan terakhir'),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
                ..._buildContent(theme),
                // Clears the floating navigation bar.
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.paddingOf(context).bottom + 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopRow(ThemeData theme) {
    final name = ref.watch(
      authControllerProvider.select((auth) => auth.me?.profile.displayName),
    );
    final who = name == null || name.trim().isEmpty ? '' : ', ${name.trim()}';
    return Row(
      children: [
        Expanded(
          child: Text(
            '$_greeting$who',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SoftIconButton(
          icon: AppIcons.calendar,
          tooltip: 'Kalender jurnal',
          onPressed: () => context.push('/journal/calendar'),
        ),
        const SizedBox(width: 4),
        SoftIconButton(
          icon: AppIcons.search,
          tooltip: 'Cari semua',
          onPressed: () => context.push('/search'),
        ),
      ],
    );
  }

  Widget _buildAsk(ThemeData theme) {
    return SoftCard(
      onTap: _openEditor,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Apa yang lewat di kepalamu?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary,
            child: Icon(AppIcons.arrowRight, size: 20, color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// An unfinished page is offered back first.
  Widget _buildDraft(ThemeData theme, JournalEntry draft) {
    return SoftCard(
      onTap: () => _openDetail(draft),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          const Icon(AppIcons.pencil, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lanjutkan draf', style: theme.textTheme.titleSmall),
                Text(
                  draft.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(AppIcons.chevronRight, color: AppColors.muted),
        ],
      ),
    );
  }

  Widget _buildSyncBanner(ThemeData theme, SyncState sync) {
    final card = _syncCard(theme, sync);
    return card == null
        ? const SizedBox.shrink()
        : Padding(padding: const EdgeInsets.only(bottom: 12), child: card);
  }

  Widget? _syncCard(ThemeData theme, SyncState sync) {
    if (!sync.initialized) {
      return null;
    }
    if (sync.conflicts > 0) {
      return SoftCard(
        color: AppColors.errorSoft,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(AppIcons.warning, color: AppColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${sync.conflicts} jurnal memiliki konflik sinkronisasi.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
            ),
            TextButton(onPressed: _showConflicts, child: const Text('Tinjau')),
          ],
        ),
      );
    }
    if (!sync.online) {
      return SoftCard(
        color: AppColors.surfaceAlt,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(AppIcons.cloudOff, color: AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                sync.pending > 0
                    ? 'Offline. ${sync.pending} perubahan menunggu sinkronisasi.'
                    : 'Offline. Jurnal yang tersimpan tetap bisa dibaca.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
            ),
          ],
        ),
      );
    }
    if (sync.syncing) {
      return SoftCard(
        color: AppColors.surfaceAlt,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text('Menyinkronkan jurnal...', style: theme.textTheme.bodySmall),
          ],
        ),
      );
    }
    if (sync.pending > 0) {
      return SoftCard(
        color: AppColors.accentSoft,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(AppIcons.sync, color: AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${sync.pending} perubahan menunggu sinkronisasi.',
                style: theme.textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.read(syncControllerProvider.notifier).syncNow(),
              child: const Text('Sinkronkan'),
            ),
          ],
        ),
      );
    }
    if (sync.error != null) {
      return SoftCard(
        color: AppColors.errorSoft,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(AppIcons.cloudOff, color: AppColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(sync.error!, style: theme.textTheme.bodySmall),
            ),
            TextButton(
              onPressed: () =>
                  ref.read(syncControllerProvider.notifier).syncNow(),
              child: const Text('Coba'),
            ),
          ],
        ),
      );
    }
    return null;
  }

  Future<void> _showConflicts() async {
    final store = ref.read(localJournalStoreProvider);
    final records = (await store.list())
        .where((record) => record.conflict)
        .toList(growable: false);
    if (!mounted) {
      return;
    }
    if (records.isEmpty) {
      await ref.read(syncControllerProvider.notifier).refreshStatus();
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text(
                'Konflik sinkronisasi',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Jurnal ini berubah di perangkat lain. Pilih versi yang ingin dipertahankan.',
                style: Theme.of(sheetContext).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted, height: 1.45),
              ),
              const SizedBox(height: 14),
              for (final record in records)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    border: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.title?.trim().isNotEmpty == true
                              ? record.title!
                              : record.content,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(sheetContext).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Di perangkat ini, diubah ${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(record.updatedAt.toLocal())}',
                          style: Theme.of(sheetContext).textTheme.labelSmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () async {
                                Navigator.of(sheetContext).pop();
                                await ref
                                    .read(syncControllerProvider.notifier)
                                    .resolveKeepServer(record.localId);
                                await _reloadList();
                              },
                              child: const Text('Pakai versi akun'),
                            ),
                            FilledButton(
                              onPressed: () async {
                                Navigator.of(sheetContext).pop();
                                await ref
                                    .read(syncControllerProvider.notifier)
                                    .resolveKeepLocal(record.localId);
                                await _reloadList();
                              },
                              child: const Text('Simpan sebagai baru'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildContent(ThemeData theme) {
    if (_loading && _items.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }

    if (_error != null && _items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: SoftCard(
              child: Column(
                children: [
                  const Icon(
                    AppIcons.cloudOff,
                    size: 38,
                    color: AppColors.muted,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _reloadList,
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    if (_items.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
          sliver: SliverToBoxAdapter(
            child: SoftCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SelaMark(size: 64),
                  const SizedBox(height: 12),
                  Text(
                    'Halaman pertamamu masih kosong',
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Satu kalimat sudah cukup. Boleh soal hari ini, cerita '
                    'lama, atau hal yang cuma lewat.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    label: 'Tulis sekarang',
                    icon: AppIcons.pencil,
                    onPressed: _openEditor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    // Older entries read in chunks: last week, then by month.
    final thisWeek = weekStart(DateTime.now());
    final lastWeek = DateUtils.addDaysToDate(thisWeek, -7);
    String group(JournalEntry entry) {
      final day = entryDay(entry);
      if (!day.isBefore(thisWeek)) return 'Minggu ini';
      if (!day.isBefore(lastWeek)) return 'Minggu lalu';
      return DateFormat('MMMM yyyy', 'id_ID').format(day);
    }

    final names = ref
        .watch(homeThemesProvider.select((state) => state.overview))
        ?.namesByJournal;
    final windowStart = ref.watch(
      homeThemesProvider.select((state) => state.window.start),
    );
    // Deleting can leave the last page empty.
    final last = (_items.length - 1) ~/ _pageSize;
    final page = _page > last ? last : _page;
    final shown = _items.skip(page * _pageSize).take(_pageSize).toList();
    final more = page < last || _hasMore;
    final loadingMore = _list.value?.loadingMore ?? false;

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        sliver: SliverList.builder(
          itemCount: shown.length,
          itemBuilder: (context, index) {
            final entry = shown[index];
            final heading = group(entry);
            final starts = index > 0
                ? group(shown[index - 1]) != heading
                : page > 0;
            // Themes are only known inside the window; older entries are left
            // unlabelled rather than called themeless.
            final known = !entryDay(entry).isBefore(windowStart);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (starts)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                    child: Text(heading, style: theme.textTheme.labelSmall),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntryCard(
                    entry: entry,
                    themes: names == null || !known
                        ? null
                        : names[entry.id] ?? const [],
                    onTap: () => _openDetail(entry),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      if (page > 0 || more)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                TextButton(
                  onPressed: page > 0
                      ? () => setState(() => _page = page - 1)
                      : null,
                  child: const Text('Sebelumnya'),
                ),
                Expanded(
                  child: Text(
                    'Halaman ${page + 1}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                TextButton(
                  onPressed: more && !loadingMore
                      ? () => _nextPage(page)
                      : null,
                  child: const Text('Berikutnya'),
                ),
              ],
            ),
          ),
        ),
    ];
  }
}
