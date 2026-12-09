import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../companion/companion_draft.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import '../themes/theme_widgets.dart';
import 'journal_models.dart';
import 'journal_revision.dart';
import 'journal_templates.dart';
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

  /// Null where themes are not available, which hides the section.
  List<ThemeRef>? _themes;
  bool _loading = true;
  bool _tagging = false;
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
        unawaited(_loadThemes());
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
        setState(() => _error = 'Tidak bisa memuat jurnal.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String get _journalId => _entry!.remoteId ?? _entry!.id;

  Future<void> _loadThemes() async {
    final entry = _entry;
    if (entry == null || entry.pendingSync || entry.conflict) {
      setState(() => _themes = null);
      return;
    }
    try {
      final themes = await ref
          .read(themeRepositoryProvider)
          .forJournal(_journalId);
      if (mounted) setState(() => _themes = themes);
    } catch (_) {
      if (mounted) setState(() => _themes = null);
    }
  }

  /// Runs one theme change, then reads the entry's themes again.
  Future<void> _tag(
    Future<void> Function(ThemeRepository themes) change,
  ) async {
    if (_tagging) return;
    setState(() => _tagging = true);
    try {
      await change(ref.read(themeRepositoryProvider));
      ref.read(journalRevisionProvider.notifier).bump();
      await _loadThemes();
    } on ApiException catch (error) {
      if (mounted) _say(error.userMessage);
    } finally {
      if (mounted) setState(() => _tagging = false);
    }
  }

  void _say(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), action: action, persist: false),
      );
  }

  Future<void> _detach(ThemeRef theme) async {
    final journalId = _journalId;
    await _tag((themes) => themes.remove(journalId, theme.id));
    if (!mounted || (_themes?.any((t) => t.id == theme.id) ?? true)) return;
    _say(
      '"${theme.name}" dilepas dari tulisan ini.',
      action: SnackBarAction(
        label: 'Urungkan',
        onPressed: () {
          if (mounted) _tag((themes) => themes.add(journalId, theme.name));
        },
      ),
    );
  }

  Future<void> _attach() async {
    var suggestions = const <String>[];
    try {
      final overview = await ref.read(themeRepositoryProvider).overview();
      final attached = {
        for (final theme in _themes ?? const <ThemeRef>[]) theme.id,
      };
      suggestions = [
        for (final theme in overview.themes)
          if (!attached.contains(theme.id)) theme.name,
      ];
    } catch (_) {}
    if (!mounted) return;
    final name = await askThemeName(
      context,
      title: 'Beri topik',
      action: 'Tambah',
      suggestions: suggestions,
    );
    if (name == null || !mounted) return;
    final journalId = _journalId;
    await _tag((themes) => themes.add(journalId, name));
  }

  Future<void> _edit() async {
    final entry = _entry;
    if (entry == null) {
      return;
    }
    await context.push<bool>('/journal/${entry.id}/edit', extra: entry);
    // Autosave may have written even when the editor reports nothing.
    if (mounted) await _load();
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
          'Jurnal ini akan dihapus dari akunmu. Tindakan ini tidak bisa dibatalkan.',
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
        ref.read(journalRevisionProvider.notifier).bump();
        context.pop(true);
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      _say(error.userMessage);
    }
  }

  void _discuss(JournalEntry entry) {
    final day = DateFormat(
      'd MMMM yyyy',
      'id_ID',
    ).format(DateTime.tryParse(entry.entryDate) ?? entry.createdAt);
    ref
        .read(companionDraftProvider.notifier)
        .suggest(
          'Aku mau bahas tulisanku "${entry.displayTitle}" yang kutulis '
          '$day.',
        );
    context.go('/companion');
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entry;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              onBack: () => context.pop(),
              actions: [
                SoftIconButton(
                  icon: AppIcons.edit,
                  tooltip: 'Edit',
                  onPressed: entry == null ? null : _edit,
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: 'Opsi jurnal',
                  enabled: entry != null,
                  style: SoftIconButton.style,
                  icon: const Icon(AppIcons.more),
                  onSelected: (_) => _delete(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'delete', child: Text('Hapus jurnal')),
                  ],
                ),
              ],
            ),
            Expanded(
              child: _loading && entry == null
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: SoftCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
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
                  : _page(theme, entry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(ThemeData theme, JournalEntry entry) {
    final synced = !entry.pendingSync && !entry.conflict;
    final themes = _themes;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(entry.displayTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            [
              'Ditulis ${DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.tryParse(entry.entryDate) ?? entry.createdAt)}',
              if (entry.isDraft) 'Draf',
            ].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          if (!synced) ...[
            const SizedBox(height: 14),
            SoftCard(
              color: entry.conflict
                  ? AppColors.errorSoft
                  : AppColors.accentSoft,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    entry.conflict ? AppIcons.warning : AppIcons.sync,
                    color: entry.conflict ? AppColors.error : AppColors.warning,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.conflict
                          ? 'Jurnal ini memiliki konflik sinkronisasi. Buka daftar jurnal untuk memilih versi.'
                          : 'Menunggu sinkronisasi. Versi ini tersimpan di perangkat.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SelectableText.rich(
            JournalTemplate.span(
              entry.content,
              const TextStyle(
                fontFamily: 'Figtree',
                fontSize: 16.5,
                height: 1.7,
                color: AppColors.ink,
              ),
            ),
          ),
          if (themes != null) ...[
            const SizedBox(height: 24),
            Text('Tema', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final item in themes)
                  InputChip(
                    label: Text(item.name),
                    selected: true,
                    showCheckmark: false,
                    tooltip: 'Lepas ${item.name}',
                    onPressed: _tagging ? null : () => _detach(item),
                  ),
                ActionChip(
                  label: const Text('+ topik'),
                  onPressed: _tagging ? null : _attach,
                ),
              ],
            ),
            if (themes.isNotEmpty)
              Text(
                'Ketuk tema untuk melepasnya.',
                style: theme.textTheme.labelSmall,
              ),
          ],
          if (synced && !entry.isDraft) ...[
            const SizedBox(height: 24),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 50)),
              onPressed: () => context.push('/journal/${entry.id}/analysis'),
              child: const Text('Analisis jurnal ini'),
            ),
          ],
          const SizedBox(height: 10),
          GradientButton(
            label: 'Bahas dengan Companion',
            onPressed: () => _discuss(entry),
          ),
        ],
      ),
    );
  }
}
