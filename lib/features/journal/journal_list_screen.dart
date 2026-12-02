import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/offline/local_store_provider.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/soft_orb.dart';
import 'journal_models.dart';
import 'offline_journal_repository.dart';
import 'sync_controller.dart';

import 'package:sela/app/theme/app_icons.dart';
import 'package:sela/shared/widgets/current_rule.dart';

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

  Future<void> _openEditor() async {
    final changed = await context.push<bool>('/journal/new');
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
      return 'Selamat pagi';
    }
    if (hour < 15) {
      return 'Selamat siang';
    }
    if (hour < 18) {
      return 'Selamat sore';
    }
    return 'Selamat malam';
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => _load(reset: true),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  sliver: SliverToBoxAdapter(child: _buildHeader(theme)),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                  sliver: SliverToBoxAdapter(child: _buildWriteCard(theme)),
                ),
                if (sync.offlineEnabled)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _buildSyncBanner(theme, sync),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  sliver: SliverToBoxAdapter(child: _buildSearch(theme)),
                ),
                SliverToBoxAdapter(child: _buildFilters()),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  sliver: SliverToBoxAdapter(child: _buildSectionHeader(theme)),
                ),
                ..._buildContent(theme),
                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),
          ),
        ),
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
        shadow: false,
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
        shadow: false,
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
        shadow: false,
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
        shadow: false,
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
        shadow: false,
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
                    shadow: false,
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
                          'Versi lokal v${record.version}',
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
                              child: const Text('Gunakan server'),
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

  Widget _buildHeader(ThemeData theme) {
    final date = DateFormat('EEEE, d MMMM', 'id_ID').format(DateTime.now());
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 4),
              Text(date, style: theme.textTheme.bodySmall),
              const SizedBox(height: 20),
              Text.rich(
                TextSpan(
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: 24,
                    height: 1.14,
                  ),
                  children: [
                    const TextSpan(text: 'Apa yang ingin kamu\n'),
                    TextSpan(
                      text: 'pahami',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: AppColors.accent,
                        fontSize: 24,
                        height: 1.14,
                      ),
                    ),
                    const TextSpan(text: ' hari ini?'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          children: [
            SoftIconButton(
              icon: AppIcons.calendar,
              tooltip: 'Kalender jurnal',
              onPressed: () => context.push('/journal/calendar'),
            ),
            const SizedBox(height: 10),
            SoftIconButton(
              icon: AppIcons.search,
              tooltip: 'Cari semua',
              onPressed: () => context.push('/search'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWriteCard(ThemeData theme) {
    return SoftCard(
      onTap: _openEditor,
      padding: const EdgeInsets.all(20),
      gradient: AppColors.primaryGradient,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tulis jurnal',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Mulai dari satu paragraf. Tidak perlu sempurna.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: const Icon(AppIcons.edit, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch(ThemeData theme) {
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
    return SizedBox(
      height: 46,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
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
                    : '${DateFormat('d MMM', 'id_ID').format(_dateRange!.start)} â€“ '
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
    );
  }

  Widget _buildSectionHeader(ThemeData theme) {
    return Row(
      children: [
        const CurrentRule(width: 18, height: 3),
        const SizedBox(width: 8),
        Text('Jurnal terbaru', style: theme.textTheme.titleLarge),
        const Spacer(),
        Text(
          '${_items.length}',
          style: theme.textTheme.labelSmall?.copyWith(color: AppColors.muted),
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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: SoftCard(
              child: Column(
                children: [
                  const SoftOrb(
                    size: 68,
                    colors: [AppColors.primaryContainer, AppColors.violet],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Mulai halaman pertama',
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tidak perlu menunggu suasana sempurna. Satu paragraf sudah cukup.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    label: 'Tulis sekarang',
                    icon: AppIcons.edit,
                    gradient: AppColors.primaryGradient,
                    foregroundColor: Colors.white,
                    onPressed: _openEditor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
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
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _JournalTile(
                entry: entry,
                onTap: () => _openDetail(entry),
              ),
            );
          },
        ),
      ),
    ];
  }
}

class _JournalTile extends StatelessWidget {
  const _JournalTile({required this.entry, required this.onTap});

  final JournalEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateTime.tryParse(entry.entryDate) ?? entry.createdAt;
    return Semantics(
      button: true,
      label:
          '${entry.displayTitle}. ${entry.isDraft ? 'Draf. ' : ''}'
          '${entry.pendingSync ? 'Menunggu sinkronisasi. ' : ''}'
          '${entry.conflict ? 'Konflik sinkronisasi. ' : ''}'
          '${entry.excerpt}',
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 52,
              decoration: BoxDecoration(
                color: entry.isDraft ? AppColors.accent : AppColors.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('d').format(date),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    DateFormat('MMM', 'id_ID').format(date),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (entry.conflict)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.errorSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Konflik',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.error,
                              fontSize: 10,
                            ),
                          ),
                        )
                      else if (entry.pendingSync)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Menunggu',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.warning,
                              fontSize: 10,
                            ),
                          ),
                        )
                      else if (entry.isDraft)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Draf',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.accent,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    entry.excerpt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Icon(
                AppIcons.chevronRight,
                size: 14,
                color: AppColors.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
