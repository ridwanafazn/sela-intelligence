import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import 'timeline_controller.dart';
import 'timeline_models.dart';

const fillSourceNames = {
  'journal': 'jurnal',
  'message': 'obrolan Companion',
  'memory': 'memori',
  'habit': 'pelacak',
  'step': 'Langkahku',
};

/// One line saying what SELA reads to fill the life line, with the switches
/// behind it.
class FillSources extends ConsumerStatefulWidget {
  const FillSources({super.key});

  @override
  ConsumerState<FillSources> createState() => _FillSourcesState();
}

class _FillSourcesState extends ConsumerState<FillSources> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(fillProvider).value;
    if (overview == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 24),
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SELA mengisi garis ini dari: ${_reading(overview)}',
                    style: muted,
                  ),
                ),
                Text(
                  _open ? 'Tutup' : 'Atur',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_open) ..._switches(overview, muted),
      ],
    );
  }

  List<Widget> _switches(FillOverview overview, TextStyle? muted) {
    Future<void> save({bool? journals, bool? chats, bool? habits}) async {
      final messenger = ScaffoldMessenger.of(context);
      final error = await ref
          .read(fillProvider.notifier)
          .setSources(
            journals: journals ?? overview.journals.on,
            chats: chats ?? overview.chats.on,
            habits: habits ?? overview.habits.on,
          );
      if (error != null) {
        messenger.showSnackBar(SnackBar(content: Text(error)));
      }
    }

    Widget row(String label, FillSource source, void Function(bool on) set) =>
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(label),
          subtitle: source.allowed
              ? null
              : Text('Dimatikan di Privasi', style: muted),
          value: source.on && source.allowed,
          onChanged: source.allowed ? set : null,
        );
    return [
      row('Jurnal', overview.journals, (on) => save(journals: on)),
      row('Memori dan Companion', overview.chats, (on) => save(chats: on)),
      row('Pelacak dan Langkahku', overview.habits, (on) => save(habits: on)),
      Text('Berlaku mulai pengisian berikutnya.', style: muted),
      if (!overview.journals.allowed ||
          !overview.chats.allowed ||
          !overview.habits.allowed)
        TextButton(
          onPressed: () => context.push('/privacy-center'),
          child: const Text('Buka Privasi'),
        ),
    ];
  }

  String _reading(FillOverview overview) {
    final names = [
      if (overview.journals.on && overview.journals.allowed) 'jurnal',
      if (overview.chats.on && overview.chats.allowed) 'memori dan Companion',
      if (overview.habits.on && overview.habits.allowed)
        'pelacak dan Langkahku',
    ];
    return names.isEmpty ? 'tidak ada' : names.join(', ');
  }
}
