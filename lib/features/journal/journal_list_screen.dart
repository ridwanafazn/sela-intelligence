import 'dart:async';
import 'dart:math' as math;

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
import '../profile/account_models.dart';
import '../profile/account_repository.dart';
import '../themes/home_pattern.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import '../themes/theme_widgets.dart';
import 'journal_models.dart';
import 'journal_revision.dart';
import 'offline_journal_repository.dart';
import 'sync_controller.dart';
import 'widgets_home.dart';

class JournalListScreen extends ConsumerStatefulWidget {
  const JournalListScreen({super.key});

  @override
  ConsumerState<JournalListScreen> createState() => _JournalListScreenState();
}

class _JournalListScreenState extends ConsumerState<JournalListScreen> {
  final _scrollController = ScrollController();
  final List<JournalEntry> _items = [];
  String? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  bool _loadingMore = false;
  bool _reloadAfter = false;
  String? _error;

  /// Null until loaded, and stays null when it cannot be: no card then, rather
  /// than one that claims nothing returns.
  ThemeOverview? _overview;
  PrivacyPreferences? _privacy;
  bool _askDismissed = true;
  bool _allowing = false;
  ThemeWindow _window = ThemeWindow(DateTime.now());
  Timer? _themePoll;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(() {
      _load(reset: true);
      _loadThemes();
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

  @override
  void dispose() {
    _themePoll?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter > 320) {
      return;
    }
    if (_loading || _loadingMore || !_hasMore) {
      return;
    }
    _load(reset: false);
  }

  Future<void> _refresh() async {
    await Future.wait([_load(reset: true), _loadThemes()]);
  }

  Future<void> _refreshAfterChange() async {
    await _refresh();
    _followThemes();
  }

  /// The server reads themes after it has answered, so look again for a while
  /// rather than leave the card as it was.
  void _followThemes() {
    _themePoll?.cancel();
    if (!mounted || _privacy?.themeExtractionEnabled != true) return;
    var looks = 0;
    _themePoll = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (++looks >= 30) timer.cancel();
      await _loadThemes();
      final overview = _overview;
      // Only the 30 newest entries are read when themes are first allowed.
      if (overview != null &&
          overview.namesByJournal.length >=
              math.min(overview.journalCount, 30)) {
        timer.cancel();
      }
    });
  }

  Future<void> _load({required bool reset}) async {
    if (_loading || _loadingMore) {
      // A change landed while loading; read again once this one is done.
      if (reset) _reloadAfter = true;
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
          .read(journalRepositoryProvider)
          .list(cursor: reset ? null : _cursor);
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
        setState(() => _error = 'Tidak bisa memuat jurnal.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
        if (_reloadAfter) {
          _reloadAfter = false;
          unawaited(_load(reset: true));
        }
      }
    }
  }

  /// Themes are extra: any failure leaves the journal list as it is.
  Future<void> _loadThemes() async {
    final window = ThemeWindow(DateTime.now());
    ThemeOverview? overview;
    PrivacyPreferences? privacy;
    String? dismissed;
    try {
      overview = await ref
          .read(themeRepositoryProvider)
          .overview(from: window.start, to: window.today);
    } catch (_) {}
    try {
      privacy = await ref.read(accountRepositoryProvider).privacy();
    } catch (_) {}
    try {
      dismissed = await ref
          .read(deviceStoreProvider)
          .read(DeviceStore.themeAskKey);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _window = window;
      // A failed reload keeps what was already shown.
      if (overview != null) _overview = overview.supported ? overview : null;
      _privacy = privacy ?? _privacy;
      _askDismissed = dismissed != null;
    });
  }

  Future<void> _allowThemes() async {
    setState(() => _allowing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final privacy = await ref
          .read(accountRepositoryProvider)
          .updatePrivacy(themeExtractionEnabled: true);
      if (!mounted) return;
      setState(() => _privacy = privacy);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Diizinkan. Temanya muncul setelah tulisanmu selesai dibaca.',
          ),
        ),
      );
      await _loadThemes();
      _followThemes();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.userMessage)));
    } finally {
      if (mounted) setState(() => _allowing = false);
    }
  }

  /// "Own topics" closes the question and opens the newest entry, where topics
  /// are added.
  Future<void> _addOwnTopics() async {
    await ref.read(deviceStoreProvider).write(DeviceStore.themeAskKey, '1');
    if (!mounted) return;
    setState(() => _askDismissed = true);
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
    ref.listen(syncControllerProvider, (previous, next) {
      if (previous?.syncing == true &&
          !next.syncing &&
          next.pending == 0 &&
          next.error == null) {
        _refresh();
      }
    });
    ref.listen(journalRevisionProvider, (_, _) => _refreshAfterChange());

    final overview = _overview;
    final privacy = _privacy;
    final draft = _items.where((entry) => entry.isDraft).firstOrNull;
    final young = overview != null && overview.journalCount < patternThreshold;
    final ready = overview != null && HomePattern.ready(overview);
    final canAsk =
        overview != null &&
        overview.journalCount > 0 &&
        !_askDismissed &&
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
              controller: _scrollController,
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
                          window: _window,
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
                                  busy: _allowing,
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
                          onPressed: () => context.push('/journal/paste'),
                          icon: const Icon(AppIcons.arrowRight, size: 18),
                          label: const Text('Tempel tulisan lamamu'),
                        ),
                        const SizedBox(height: 12),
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
    final name = ref.watch(authControllerProvider).me?.profile.displayName;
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
                                await _load(reset: true);
                              },
                              child: const Text('Pakai versi akun'),
                            ),
                            FilledButton(
                              onPressed: () async {
                                Navigator.of(sheetContext).pop();
                                await ref
                                    .read(syncControllerProvider.notifier)
                                    .resolveKeepLocal(record.localId);
                                await _load(reset: true);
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
                    onPressed: () => _load(reset: true),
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

    final names = _overview?.namesByJournal;
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        sliver: SliverList.builder(
          itemCount: _items.length + (_hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= _items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }
            final entry = _items[index];
            final heading = group(entry);
            final starts = index > 0 && group(_items[index - 1]) != heading;
            // Themes are only known inside the window; older entries are left
            // unlabelled rather than called themeless.
            final known = !entryDay(entry).isBefore(_window.start);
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
    ];
  }
}
