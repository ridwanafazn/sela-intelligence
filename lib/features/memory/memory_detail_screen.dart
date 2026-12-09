import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import 'memory_labels.dart';
import 'memory_models.dart';
import 'memory_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class MemoryDetailScreen extends ConsumerStatefulWidget {
  const MemoryDetailScreen({super.key, required this.memoryId});

  final String memoryId;

  @override
  ConsumerState<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends ConsumerState<MemoryDetailScreen> {
  MemoryDetail? _memory;
  bool _loading = true;
  bool _working = false;
  String? _error;

  /// True once this memory changed here, so the list reloads on return.
  bool _changed = false;

  /// The record on screen. A correction replaces the memory with a new one, so
  /// later actions must use its id, not the id the screen was opened with.
  String get _currentId {
    final id = _memory?.id;
    return id == null || id.isEmpty ? widget.memoryId : id;
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final memory = await ref
          .read(memoryRepositoryProvider)
          .get(widget.memoryId);
      if (mounted) {
        setState(() => _memory = memory);
      }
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
        setState(() => _error = 'Tidak bisa memuat memory.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _feedback(String action, {String? correctedContent}) async {
    setState(() => _working = true);
    try {
      final updated = await ref
          .read(memoryRepositoryProvider)
          .feedback(
            id: _currentId,
            action: action,
            correctedContent: correctedContent,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _memory = updated;
        _changed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'correct'
                ? 'Memory dikoreksi.'
                : action == 'reject'
                ? 'Memory ditolak.'
                : 'Memory dikonfirmasi.',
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
        setState(() => _working = false);
      }
    }
  }

  Future<void> _correct() async {
    final memory = _memory;
    if (memory == null) {
      return;
    }
    final corrected = await showDialog<String>(
      context: context,
      builder: (context) => _CorrectMemoryDialog(initialText: memory.content),
    );
    if (corrected != null) {
      await _feedback('correct', correctedContent: corrected);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus memory?'),
        content: const Text(
          'Memory ini akan dihapus. Jurnal dan percakapan aslinya tidak berubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    setState(() => _working = true);
    try {
      await ref.read(memoryRepositoryProvider).delete(_currentId);
      if (mounted) {
        context.pop(true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
        setState(() => _working = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final memory = _memory;
    return PopScope<bool>(
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.pop(true);
        }
      },
      child: Scaffold(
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
                        onPressed: () => context.pop(_changed),
                      ),
                      const Spacer(),
                      if (memory != null)
                        SoftIconButton(
                          icon: AppIcons.delete,
                          tooltip: 'Hapus',
                          danger: true,
                          onPressed: _working ? null : _delete,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? Center(
                          child: SoftCard(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: _load,
                                  child: const Text('Coba lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : memory == null
                      ? const Center(child: Text('Memory tidak ditemukan.'))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                StatusChip(
                                  label: _statusLabel(memory.status),
                                  color: _statusColor(memory.status),
                                  background: _statusColor(memory.status)
                                      .withValues(alpha: 0.12),
                                ),
                                if (memory.isSensitive)
                                  const StatusChip(
                                    label: 'Sensitif',
                                    color: AppColors.warning,
                                    background: AppColors.accentSoft,
                                    icon: AppIcons.lock,
                                  ),
                                StatusChip(
                                  label:
                                      '${(memory.confidence * 100).round()}% yakin',
                                  color: AppColors.primary,
                                  background: AppColors.primaryContainer,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              memory.content,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed:
                                      _working || memory.status == 'active'
                                      ? null
                                      : () => _feedback('confirm'),
                                  icon: const Icon(AppIcons.check, size: 16),
                                  label: const Text('Konfirmasi'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _working ? null : _correct,
                                  icon: const Icon(AppIcons.edit, size: 16),
                                  label: const Text('Koreksi'),
                                ),
                                OutlinedButton.icon(
                                  onPressed:
                                      _working || memory.status == 'rejected'
                                      ? null
                                      : () => _feedback('reject'),
                                  icon: const Icon(AppIcons.close, size: 16),
                                  label: const Text('Tolak'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            SoftCard(
                              color: AppColors.surfaceAlt,
                              child: Column(
                                children: [
                                  _InfoRow(
                                    label: 'Kategori',
                                    value: memory.category == null
                                        ? 'Belum ada'
                                        : memoryCategoryLabel(memory.category),
                                  ),
                                  _InfoRow(
                                    label: 'Sumber',
                                    value: '${memory.sourceCount}',
                                  ),
                                  _InfoRow(
                                    label: 'Dibuat',
                                    value: DateFormat(
                                      'd MMM yyyy',
                                      'id_ID',
                                    ).format(memory.createdAt),
                                  ),
                                  if (memory.lastConfirmedAt != null)
                                    _InfoRow(
                                      label: 'Dikonfirmasi',
                                      value: DateFormat(
                                        'd MMM yyyy',
                                        'id_ID',
                                      ).format(memory.lastConfirmedAt!),
                                    ),
                                ],
                              ),
                            ),
                            if (memory.conflictsWith.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              SoftCard(
                                color: AppColors.accentSoft,
                                child: Row(
                                  children: [
                                    const Icon(
                                      AppIcons.compare,
                                      color: AppColors.warning,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Memory ini memiliki ${memory.conflictsWith.length} catatan yang tampak bertentangan. '
                                        'Keduanya tetap disimpan untuk kamu tinjau.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(height: 1.45),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            Text(
                              'Sumber memory',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            if (memory.sources.isEmpty)
                              Text(
                                'Belum ada sumber yang tersedia.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.muted,
                                ),
                              )
                            else
                              for (final source in memory.sources)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: SoftCard(
                                    padding: const EdgeInsets.all(14),
                                    border: true,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          source.sourceType == 'journal'
                                              ? AppIcons.journal
                                              : AppIcons.chat,
                                          size: 17,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                source.sourceDeleted
                                                    ? 'Sumber telah dihapus.'
                                                    : (source.excerpt ??
                                                          (source.sourceType ==
                                                                  'journal'
                                                              ? 'Sumber jurnal'
                                                              : 'Sumber percakapan')),
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      height: 1.45,
                                                      color:
                                                          source.sourceDeleted
                                                          ? AppColors.muted
                                                          : null,
                                                    ),
                                              ),
                                              if (source.sourceDate !=
                                                  null) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  DateFormat(
                                                    'd MMM yyyy',
                                                    'id_ID',
                                                  ).format(source.sourceDate!),
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: AppColors.muted,
                                                      ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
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
      'candidate' => AppColors.warning,
      'active' => AppColors.success,
      'rejected' => AppColors.error,
      _ => AppColors.muted,
    };
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Owns its text controller so it is disposed only after the dialog is gone.
class _CorrectMemoryDialog extends StatefulWidget {
  const _CorrectMemoryDialog({required this.initialText});

  final String initialText;

  @override
  State<_CorrectMemoryDialog> createState() => _CorrectMemoryDialogState();
}

class _CorrectMemoryDialogState extends State<_CorrectMemoryDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Koreksi memory'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Memory asli tetap disimpan sebagai riwayat. Versi baru akan menjadi memory aktif.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Tulis memory yang benar...',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_controller.text.trim().isEmpty) {
              setState(() => _error = 'Isi konten memory.');
              return;
            }
            Navigator.pop(context, _controller.text.trim());
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
