import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/soft_card.dart';
import 'step_controller.dart';
import 'step_models.dart';

/// One step with what can be done about it. [asking] is the check-in form, with
/// a question on top; letting go is as easy as finishing.
class StepCard extends ConsumerStatefulWidget {
  const StepCard({super.key, required this.step, this.asking = false});

  final SavedStep step;
  final bool asking;

  @override
  ConsumerState<StepCard> createState() => _StepCardState();
}

class _StepCardState extends ConsumerState<StepCard> {
  bool _working = false;

  StepsController get _steps => ref.read(stepsProvider.notifier);

  Future<void> _run(Future<String?> Function() change) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _working = true);
    final error = await change();
    if (mounted) setState(() => _working = false);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _finish() async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _NoteDialog(),
    );
    if (note == null || !mounted) return;
    await _run(
      () => _steps.finish(widget.step, note: note.isEmpty ? null : note),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final step = widget.step;
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      color: widget.asking ? AppColors.accentSoft : AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.asking) ...[
            Text('Gimana langkah ini?', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
          ],
          Text(step.text, style: theme.textTheme.bodyMedium),
          if (step.note != null) ...[
            const SizedBox(height: 4),
            Text(step.note!, style: theme.textTheme.bodySmall),
          ],
          if (step.status == 'dropped') ...[
            const SizedBox(height: 4),
            Text('Dilepas', style: theme.textTheme.labelSmall),
          ],
          Wrap(
            spacing: 4,
            children: [
              if (step.isOpen) ...[
                TextButton(
                  onPressed: _working ? null : _finish,
                  child: const Text('Sudah dicoba'),
                ),
                if (step.due)
                  TextButton(
                    onPressed: _working
                        ? null
                        : () => _run(() => _steps.later(step)),
                    child: const Text('Nanti'),
                  ),
                TextButton(
                  onPressed: _working
                      ? null
                      : () => _run(() => _steps.drop(step)),
                  child: const Text('Lepaskan'),
                ),
              ] else
                TextButton(
                  onPressed: _working
                      ? null
                      : () => _run(() => _steps.remove(step)),
                  child: const Text('Hapus'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// How it went. Saying nothing is fine.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Bagaimana hasilnya?'),
      content: TextField(
        controller: _note,
        maxLines: 3,
        maxLength: 500,
        decoration: const InputDecoration(hintText: 'Boleh dikosongkan'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _note.text.trim()),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
