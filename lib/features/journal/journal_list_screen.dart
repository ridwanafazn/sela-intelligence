import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/offline/local_store_provider.dart';
import '../../core/providers.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/sela_mark.dart';
import '../../shared/widgets/soft_card.dart';
import 'journal_models.dart';
import 'journal_templates.dart';
import 'offline_journal_repository.dart';
import 'sync_controller.dart';
import 'widgets_home.dart';

import 'package:sela/app/theme/app_icons.dart';

class JournalListScreen extends ConsumerStatefulWidget {
  const JournalListScreen({super.key});

  @override
  ConsumerState<JournalListScreen> createState() => _JournalListScreenState();
}

class _JournalListScreenState extends ConsumerState<JournalListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final List<JournalEntry> _items = [];
  String? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  String _query = '';
  String? _statusFilter;
  DateTimeRange? _dateRange;
  bool _showFilters = false;

  /// The newest unfiltered entries, so filtering never redraws the week.
  List<JournalEntry> _recent = const [];

  bool get _filtering =>
      _query.isNotEmpty || _statusFilter != null || _dateRange != null;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(() => _load(reset: true));
  }

  @override
  void dispose() {
    _searchController.dispose();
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
          .read(journalRepositoryProvider)
          .list(
            cursor: reset ? null : _cursor,
            query: _query,
            status: _statusFilter,
            from: _formatDate(_dateRange?.start),
            to: _formatDate(_dateRange?.end),
          );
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
        if (!_filtering) _recent = List.of(_items);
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
      }
    }
  }

  String? _formatDate(DateTime? value) {
    if (value == null) {
      return null;
    }
    return DateFormat('yyyy-MM-dd').format(value);
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: _dateRange,
      helpText: 'Pilih rentang tanggal',
      saveText: 'Terapkan',
    );
    if (range == null || !mounted) {
      return;
    }
    setState(() => _dateRange = range);
    await _load(reset: true);
  }

  Future<void> _openEditor([JournalTemplate? template]) async {
    final changed = await context.push<bool>(
      template == null
          ? '/journal/new'
          : '/journal/new?template=${template.id}',
    );
    if (changed == true) {
      await _load(reset: true);
    }
  }

  Future<void> _openDetail(JournalEntry entry) async {
    final changed = await context.push<bool>('/journal/${entry.id}');
    if (changed == true) {
      await _load(reset: true);
    }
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
        _load(reset: true);
      }
    });
    final draft = _recent.where((entry) => entry.isDraft).firstOrNull;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'tulis',
        tooltip: 'Tulis jurnal',
        onPressed: _openEditor,
        icon: const Icon(AppIcons.pencil),
        label: const Text('Tulis'),
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(theme)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverList.list(
                children: [
                  if (sync.offlineEnabled) ...[
                    _buildSyncBanner(theme, sync),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Mulai dari satu baris',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  TemplatePicker(onPick: _openEditor),
                  if (draft != null) ...[
                    const SizedBox(height: 12),
                    _buildDraft(theme, draft),
                  ],
                ],
              ),
            ),
            SliverToBoxAdapter(child: _buildListHeader(theme)),
            if (_showFilters || _filtering)
              SliverToBoxAdapter(child: _buildFilters()),
            ..._buildContent(theme),
            const SliverToBoxAdapter(child: SizedBox(height: 88)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    final name = ref.watch(authControllerProvider).me?.profile.displayName;
    final who = name == null || name.trim().isEmpty ? '' : ', ${name.trim()}';
    return PageHeader(
      title: 'SELA',
      actions: [
        IconButton(
          tooltip: 'Kalender jurnal',
          onPressed: () => context.push('/journal/calendar'),
          icon: const Icon(AppIcons.calendar),
        ),
        IconButton(
          tooltip: 'Cari semua',
          onPressed: () => context.push('/search'),
          icon: const Icon(AppIcons.search),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$_greeting$who. Apa yang paling nempel hari ini?',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            WeekLine(entries: _recent, today: DateTime.now()),
          ],
        ),
      ),
    );
  }

  /// An unfinished page is offered back first.
  Widget _buildDraft(ThemeData theme, JournalEntry draft) {
    return SoftCard(
      onTap: () => _openDetail(draft),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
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

  Widget _buildListHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 8, 4),
      child: Row(
        children: [
          Expanded(child: Text('Jurnal', style: theme.textTheme.titleLarge)),
          TextButton.icon(
            onPressed: () => setState(() => _showFilters = !_showFilters),
            icon: const Icon(AppIcons.tune, size: 18),
            label: Text(_showFilters ? 'Tutup filter' : 'Saring'),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncBanner(ThemeData theme, SyncState sync) {
    if (!sync.initialized) {
      return const SizedBox.shrink();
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
    return const SizedBox.shrink();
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

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onChanged: (_) => setState(() {}),
      onSubmitted: (value) {
        _query = value;
        unawaited(_load(reset: true));
      },
      decoration: InputDecoration(
        hintText: 'Cari jurnal...',
        prefixIcon: const Icon(AppIcons.search, color: AppColors.muted),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () {
                  _searchController.clear();
                  _query = '';
                  setState(() {});
                  unawaited(_load(reset: true));
                },
                icon: const Icon(AppIcons.close),
              ),
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildSearch(),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _statusFilter == null,
                onSelected: (_) {
                  setState(() => _statusFilter = null);
                  unawaited(_load(reset: true));
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Aktif'),
                selected: _statusFilter == 'active',
                onSelected: (_) {
                  setState(() => _statusFilter = 'active');
                  unawaited(_load(reset: true));
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Draf'),
                selected: _statusFilter == 'draft',
                onSelected: (_) {
                  setState(() => _statusFilter = 'draft');
                  unawaited(_load(reset: true));
                },
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(
                  AppIcons.calendar,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(
                  _dateRange == null
                      ? 'Tanggal'
                      : '${DateFormat('d MMM', 'id_ID').format(_dateRange!.start)} – '
                            '${DateFormat('d MMM', 'id_ID').format(_dateRange!.end)}',
                ),
                onPressed: _pickDateRange,
              ),
              if (_dateRange != null)
                IconButton(
                  tooltip: 'Hapus filter tanggal',
                  onPressed: () {
                    setState(() => _dateRange = null);
                    unawaited(_load(reset: true));
                  },
                  icon: const Icon(AppIcons.close, size: 18),
                ),
            ],
          ),
        ),
      ],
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverToBoxAdapter(
            child: SoftCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SelaMark(size: 64),
                  const SizedBox(height: 12),
                  Text(
                    _filtering
                        ? 'Tidak ada yang cocok'
                        : 'Mulai halaman pertama',
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _filtering ? 'Ubah kata kunci atau filter.' : 'Satu baris sudah cukup. Pilih templat di atas atau tulis bebas.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (!_filtering) ...[
                    const SizedBox(height: 14),
                    GradientButton(
                      label: 'Tulis sekarang',
                      icon: AppIcons.pencil,
                      onPressed: _openEditor,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ];
    }

    // Entries read in chunks: this week, last week, then by month.
    final thisWeek = weekStart(DateTime.now());
    final lastWeek = DateUtils.addDaysToDate(thisWeek, -7);
    String group(JournalEntry entry) {
      final day = entryDay(entry);
      if (!day.isBefore(thisWeek)) return 'Minggu ini';
      if (!day.isBefore(lastWeek)) return 'Minggu lalu';
      return DateFormat('MMMM yyyy', 'id_ID').format(day);
    }

    return [
      SliverList.builder(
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
          final first = index == 0 || group(_items[index - 1]) != heading;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (first)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Text(heading, style: theme.textTheme.labelSmall),
                ),
              JournalRow(entry: entry, onTap: () => _openDetail(entry)),
              const Divider(),
            ],
          );
        },
      ),
    ];
  }
}
