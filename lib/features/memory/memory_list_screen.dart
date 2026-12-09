import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import 'memory_labels.dart';
import 'memory_list_controller.dart';
import 'memory_models.dart';

import 'package:sela/app/theme/app_icons.dart';

class MemoryListScreen extends ConsumerStatefulWidget {
  const MemoryListScreen({super.key});

  @override
  ConsumerState<MemoryListScreen> createState() => _MemoryListScreenState();
}

class _MemoryListScreenState extends ConsumerState<MemoryListScreen> {
  bool _togglingConsent = false;

  void _say(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _reload({String? status}) async {
    _say(await ref.read(memoryListProvider.notifier).reload(status: status));
  }

  Future<void> _toggleConsent(bool granted) async {
    setState(() => _togglingConsent = true);
    try {
      await ref.read(memoryListProvider.notifier).setConsent(granted);
      _say(
        granted
            ? 'Consent memory sensitif diberikan.'
            : 'Consent memory sensitif dicabut.',
      );
    } on ApiException catch (error) {
      _say(error.userMessage);
    } finally {
      if (mounted) setState(() => _togglingConsent = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = ref.watch(memoryListProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                      icon: AppIcons.arrowBack,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 12),
                    Text('Memory', style: theme.textTheme.titleLarge),
                    const Spacer(),
                    SoftIconButton(
                      icon: AppIcons.graph,
                      tooltip: 'Grafik memory',
                      onPressed: () => context.push('/memories/graph'),
                    ),
                    const SizedBox(width: 4),
                    SoftIconButton(
                      icon: AppIcons.refresh,
                      tooltip: 'Muat ulang',
                      onPressed: _reload,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _reload,
                  child: _body(theme, list),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(ThemeData theme, AsyncValue<MemoryListState> list) {
    final data = list.value;
    final items = data?.items ?? const <MemoryItem>[];
    final showItems = data != null && !data.reloading && items.isNotEmpty;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          sliver: SliverList.list(
            children: [
              Text(
                'Yang SELA ingat tentangmu',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Memory membantu SELA memahami konteksmu. Kamu bisa mengoreksi atau menghapusnya.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              const OfflineNotice(
                feature: 'Memory',
                message: 'Menampilkan memory tersimpan. Koreksi dan perubahan memerlukan koneksi.',
              ),
              const SizedBox(height: 4),
              SoftCard(
                color: AppColors.surfaceAlt,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Izinkan memory sensitif',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            data?.consent?.granted == true
                                ? 'Konten sensitif dapat disimpan dengan consent.'
                                : 'Default: konten sensitif dilewati.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch.adaptive(
                      value: data?.consent?.granted ?? false,
                      onChanged: _togglingConsent || data == null
                          ? null
                          : _toggleConsent,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in const [
                    ('all', 'Semua'),
                    ('candidate', 'Kandidat'),
                    ('active', 'Aktif'),
                    ('rejected', 'Ditolak'),
                    ('superseded', 'Digantikan'),
                  ])
                    ChoiceChip(
                      label: Text(option.$2),
                      selected: (data?.status ?? 'all') == option.$1,
                      onSelected: data == null
                          ? null
                          : (_) => _reload(status: option.$1),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (list.isLoading || (data?.reloading ?? false))
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (list.hasError && data == null)
                EmptyState(
                  icon: AppIcons.cloudOff,
                  title: 'Tidak bisa memuat memory',
                  message: list.error is ApiException
                      ? (list.error as ApiException).userMessage
                      : 'Tidak bisa memuat memory.',
                  action: OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Coba lagi'),
                  ),
                )
              else if (items.isEmpty)
                const EmptyState(
                  icon: AppIcons.brain,
                  title: 'Belum ada memory',
                  message: 'Memory muncul setelah SELA memproses jurnal atau percakapan yang cukup.',
                ),
            ],
          ),
        ),
        if (showItems)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MemoryCard(
                    item: item,
                    onTap: () async {
                      final changed = await context.push<bool>(
                        '/memories/${item.id}',
                      );
                      if (changed == true) await _reload();
                    },
                  ),
                );
              },
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
          sliver: SliverToBoxAdapter(
            child: data != null && data.hasMore && !data.reloading
                ? Center(
                    child: TextButton(
                      onPressed: data.loadingMore
                          ? null
                          : () async => _say(
                              await ref
                                  .read(memoryListProvider.notifier)
                                  .loadMore(),
                            ),
                      child: Text(
                        data.loadingMore ? 'Memuat...' : 'Muat lebih banyak',
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({required this.item, required this.onTap});

  final MemoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(
                label: _statusLabel(item.status),
                color: _statusColor(item.status),
                background: _statusColor(item.status).withValues(alpha: 0.12),
              ),
              if (item.isSensitive) ...[
                const SizedBox(width: 6),
                const StatusChip(
                  label: 'Sensitif',
                  color: AppColors.accent,
                  background: AppColors.accentSoft,
                  icon: AppIcons.lock,
                ),
              ],
              const Spacer(),
              Text(
                DateFormat('d MMM', 'id_ID').format(item.updatedAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.content,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (item.category != null)
                Text(
                  memoryCategoryLabel(item.category),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              const Spacer(),
              const Icon(AppIcons.link, size: 14, color: AppColors.muted),
              const SizedBox(width: 4),
              Text(
                '${item.sourceCount} sumber',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusLabel(String value) {
    return switch (value) {
      'candidate' => 'Kandidat',
      'active' => 'Aktif',
      'rejected' => 'Ditolak',
      'superseded' => 'Digantikan',
      'deleted' => 'Dihapus',
      _ => 'Lainnya',
    };
  }

  Color _statusColor(String value) {
    return switch (value) {
      'candidate' => AppColors.accent,
      'active' => AppColors.success,
      'rejected' => AppColors.error,
      _ => AppColors.muted,
    };
  }
}
