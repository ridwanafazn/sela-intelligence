import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/soft_card.dart';
import 'journal_models.dart';
import 'offline_journal_repository.dart';

class JournalDetailScreen extends ConsumerStatefulWidget {
  const JournalDetailScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<JournalDetailScreen> createState() =>
      _JournalDetailScreenState();
}

class _JournalDetailScreenState extends ConsumerState<JournalDetailScreen> {
  JournalEntry? _entry;
  bool _loading = true;
  String? _error;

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
      final entry = await ref
          .read(journalRepositoryProvider)
          .get(widget.entryId);
      if (mounted) {
        setState(() => _entry = entry);
      }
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
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _edit() async {
    final entry = _entry;
    if (entry == null) {
      return;
    }
    final changed = await context.push<bool>(
      '/journal/${entry.id}/edit',
      extra: entry,
    );
    if (changed == true) {
      await _load();
    }
  }

  Future<void> _delete() async {
    final entry = _entry;
    if (entry == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus jurnal?'),
        content: const Text(
          'Jurnal ini akan dihapus dari akun Anda. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    try {
      await ref
          .read(journalRepositoryProvider)
          .delete(id: entry.id, version: entry.version);
      if (mounted) {
        context.pop(true);
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).logout();
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.userMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entry;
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
                    _CircleButton(
                      icon: Icons.arrow_back,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const Spacer(),
                    _CircleButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit',
                      onPressed: entry == null ? null : _edit,
                    ),
                    const SizedBox(width: 8),
                    _CircleButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Hapus',
                      onPressed: entry == null ? null : _delete,
                      danger: true,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: SoftCard(
                            child: Column(
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 14),
                                OutlinedButton(
                                  onPressed: _load,
                                  child: const Text('Coba lagi'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : entry == null
                    ? const Center(child: Text('Jurnal tidak ditemukan.'))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 40),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: AppColors.cardShadow,
                                  ),
                                  child: Text(
                                    DateFormat(
                                      'EEEE, d MMMM yyyy',
                                      'id_ID',
                                    ).format(
                                      DateTime.tryParse(entry.entryDate) ??
                                          entry.createdAt,
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                                if (entry.isDraft) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.claySoft,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Draf',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: AppColors.clay),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (entry.conflict) ...[
                              const SizedBox(height: 12),
                              SoftCard(
                                color: AppColors.errorSoft,
                                shadow: false,
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppColors.error,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Jurnal ini memiliki konflik sinkronisasi. Buka daftar jurnal untuk memilih versi.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(height: 1.45),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else if (entry.pendingSync) ...[
                              const SizedBox(height: 12),
                              SoftCard(
                                color: AppColors.claySoft,
                                shadow: false,
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.sync,
                                      color: AppColors.warning,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Menunggu sinkronisasi. Versi ini tersimpan di perangkat.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(height: 1.45),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (!entry.isDraft &&
                                !entry.pendingSync &&
                                !entry.conflict) ...[
                              const SizedBox(height: 14),
                              SoftCard(
                                onTap: () => context.push(
                                  '/journal/${entry.id}/analysis',
                                ),
                                padding: const EdgeInsets.all(15),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.lavenderSoft,
                                    AppColors.primaryContainer,
                                  ],
                                ),
                                shadow: false,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome,
                                      size: 20,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Analisis jurnal ini',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 13,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            Text(
                              entry.displayTitle,
                              style: const TextStyle(
                                fontFamily: 'Lora',
                                fontSize: 30,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              width: 42,
                              height: 3,
                              decoration: BoxDecoration(
                                color: AppColors.clay,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 22),
                            SelectableText(
                              entry.content,
                              style: const TextStyle(
                                fontFamily: 'Lora',
                                fontSize: 18,
                                height: 1.8,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(
                              'Versi ${entry.version}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.outline,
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

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.danger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onPressed,
          child: Ink(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              boxShadow: AppColors.cardShadow,
            ),
            child: Icon(
              icon,
              size: 20,
              color: danger ? AppColors.error : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
