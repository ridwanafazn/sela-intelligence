import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'journal_models.dart';
import 'journal_repository.dart';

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
      appBar: AppBar(
        title: const Text('Jurnal'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: entry == null ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Hapus',
            onPressed: entry == null ? null : _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: _load,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : entry == null
          ? const Center(child: Text('Jurnal tidak ditemukan.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entry.isDraft)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Chip(
                        label: const Text('Draf'),
                        backgroundColor: theme.colorScheme.secondaryContainer,
                      ),
                    ),
                  Text(
                    entry.displayTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(
                      DateTime.tryParse(entry.entryDate) ?? entry.createdAt,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 2,
                    margin: const EdgeInsets.only(top: 14, bottom: 22),
                    color: AppColors.clay,
                  ),
                  SelectableText(
                    entry.content,
                    style: const TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 18,
                      height: 1.75,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Versi ${entry.version}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
