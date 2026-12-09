import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../companion/companion_draft.dart';
import '../themes/theme_models.dart';
import '../themes/theme_widgets.dart';
import 'journal_detail_controller.dart';
import 'journal_models.dart';
import 'journal_templates.dart';

class JournalDetailScreen extends ConsumerStatefulWidget {
  const JournalDetailScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<JournalDetailScreen> createState() =>
      _JournalDetailScreenState();
}

class _JournalDetailScreenState extends ConsumerState<JournalDetailScreen> {
  JournalDetailController get _controller =>
      ref.read(journalDetailProvider(widget.entryId).notifier);

  JournalDetailState get _state =>
      ref.read(journalDetailProvider(widget.entryId)).value ??
      const JournalDetailState();

  JournalEntry? get _entry => _state.entry;

  List<ThemeRef>? get _themes => _state.themes;

  void _say(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), action: action, persist: false),
      );
  }

  Future<void> _detach(ThemeRef theme) async {
    final error = await _controller.detach(theme);
    if (error != null) {
      if (mounted) _say(error);
      return;
    }
    if (!mounted || (_themes?.any((t) => t.id == theme.id) ?? true)) return;
    _say(
      '"${theme.name}" dilepas dari tulisan ini.',
      action: SnackBarAction(
        label: 'Urungkan',
        onPressed: () async {
          if (!mounted) return;
          final error = await _controller.attach(theme.name);
          if (error != null && mounted) _say(error);
        },
      ),
    );
  }

  Future<void> _attach() async {
    final suggestions = await _controller.themeSuggestions();
    if (!mounted) return;
    final name = await askThemeName(
      context,
      title: 'Beri topik',
      action: 'Tambah',
      suggestions: suggestions,
    );
    if (name == null || !mounted) return;
    final error = await _controller.attach(name);
    if (error != null && mounted) _say(error);
  }

  Future<void> _edit() async {
    final entry = _entry;
    if (entry == null) {
      return;
    }
    await context.push<bool>('/journal/${entry.id}/edit', extra: entry);
    // Autosave may have written even when the editor reports nothing.
    if (mounted) await _controller.reload();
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

    final result = await _controller.delete();
    if (!mounted) {
      return;
    }
    if (result.deleted) {
      context.pop(true);
    } else if (result.message != null) {
      _say(result.message!);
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
    final async = ref.watch(journalDetailProvider(widget.entryId));
    final state = async.value ?? const JournalDetailState();
    final entry = state.entry;
    final error = state.error;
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
              child: async.isLoading && entry == null
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: SoftCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                error,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton(
                                onPressed: _controller.reload,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : entry == null
                  ? const Center(child: Text('Jurnal tidak ditemukan.'))
                  : _page(theme, entry, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(ThemeData theme, JournalEntry entry, JournalDetailState state) {
    final synced = !entry.pendingSync && !entry.conflict;
    final themes = state.themes;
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
                    onPressed: state.tagging ? null : () => _detach(item),
                  ),
                ActionChip(
                  label: const Text('+ topik'),
                  onPressed: state.tagging ? null : _attach,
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
