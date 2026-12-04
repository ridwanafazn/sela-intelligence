import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import 'memory_labels.dart';
import 'memory_models.dart';
import 'memory_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class MemoryListScreen extends ConsumerStatefulWidget {
  const MemoryListScreen({super.key});

  @override
  ConsumerState<MemoryListScreen> createState() => _MemoryListScreenState();
}

class _MemoryListScreenState extends ConsumerState<MemoryListScreen> {
  final List<MemoryItem> _items = [];
  MemoryConsent? _consent;
  String _status = 'all';
  String? _cursor;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _togglingConsent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrap);
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = ref.read(memoryRepositoryProvider);
      final consent = await repository.consent();
      final page = await repository.list(status: _status);
      if (!mounted) {
        return;
      }
      setState(() {
        _consent = consent;
        _items
          ..clear()
          ..addAll(page.items);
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
        setState(() => _error = 'Tidak bisa memuat memory.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _load({required bool reset}) async {
    if (_loadingMore) {
      return;
    }
    if (!reset && (!_hasMore || _loading)) {
      return;
    }
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _loadingMore = true);
    }
    try {
      final page = await ref
          .read(memoryRepositoryProvider)
          .list(status: _status, cursor: reset ? null : _cursor);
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
      if (mounted) {
        setState(() => _error = error.userMessage);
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

  Future<void> _toggleConsent(bool granted) async {
    setState(() => _togglingConsent = true);
    try {
      final consent = await ref
          .read(memoryRepositoryProvider)
          .updateConsent(granted);
      if (!mounted) {
        return;
      }
      setState(() => _consent = consent);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            granted
                ? 'Consent memory sensitif diberikan.'
                : 'Consent memory sensitif dicabut.',
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _togglingConsent = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                      onPressed: _bootstrap,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _bootstrap,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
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
                                    _consent?.granted == true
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
                              value: _consent?.granted ?? false,
                              onChanged: _togglingConsent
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
                              selected: _status == option.$1,
                              onSelected: (_) {
                                setState(() => _status = option.$1);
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
                          title: 'Tidak bisa memuat memory',
                          message: _error!,
                          action: OutlinedButton(
                            onPressed: _bootstrap,
                            child: const Text('Coba lagi'),
                          ),
                        )
                      else if (_items.isEmpty)
                        const EmptyState(
                          icon: AppIcons.brain,
                          title: 'Belum ada memory',
                          message: 'Memory muncul setelah SELA memproses jurnal atau percakapan yang cukup.',
                        )
                      else
                        for (final item in _items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _MemoryCard(
                              item: item,
                              onTap: () async {
                                final changed = await context.push<bool>(
                                  '/memories/${item.id}',
                                );
                                if (changed == true) {
                                  await _load(reset: true);
                                }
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
        ),
      ),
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
