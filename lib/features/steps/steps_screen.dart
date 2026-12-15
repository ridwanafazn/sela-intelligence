import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'step_card.dart';
import 'step_controller.dart';
import 'step_models.dart';

class StepsScreen extends ConsumerStatefulWidget {
  const StepsScreen({super.key});

  @override
  ConsumerState<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends ConsumerState<StepsScreen> {
  static const _page = 10;

  /// How many finished or dropped steps are on screen.
  int _closedShown = _page;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _NewStepDialog(),
    );
    if (text == null || text.isEmpty) return;
    final error = await ref.read(stepsProvider.notifier).add(text);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = ref.watch(stepsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              TopBar(
                center: const Text('Langkahku'),
                actions: [
                  SoftIconButton(
                    icon: AppIcons.plus,
                    tooltip: 'Tambah langkah',
                    onPressed: () => _add(context, ref),
                  ),
                ],
              ),
              Expanded(
                child: steps.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(
                    child: SoftCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            error is ApiException
                                ? error.userMessage
                                : 'Tidak bisa memuat langkah.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () => ref.invalidate(stepsProvider),
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? EmptyState(
                          icon: AppIcons.sparkle,
                          title: 'Belum ada langkah',
                          message:
                              'Simpan satu hal kecil yang mau kamu coba, dari '
                              'insight atau tulis sendiri. Tiga hari lagi SELA '
                              'menanyakan kabarnya di halaman utama.',
                          action: GradientButton(
                            label: 'Tambah langkah',
                            icon: AppIcons.plus,
                            onPressed: () => _add(context, ref),
                          ),
                        )
                      : _list(context, items),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<SavedStep> items) {
    final theme = Theme.of(context);
    final closed = items.where((step) => !step.isOpen).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
      children: [
        const AccentHeading('Hal kecil yang *kamu coba*'),
        const SizedBox(height: 6),
        Text(
          'Tanpa target dan tanpa hitungan. Melepas juga boleh.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.muted,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        for (final step in items.where((step) => step.isOpen)) ...[
          StepCard(key: ValueKey(step.id), step: step, asking: step.due),
          const SizedBox(height: 10),
        ],
        if (closed.isNotEmpty) ...[
          const SectionTitle('Sebelumnya'),
          const SizedBox(height: 8),
          for (final step in closed.take(_closedShown)) ...[
            StepCard(key: ValueKey(step.id), step: step),
            const SizedBox(height: 10),
          ],
          if (closed.length > _closedShown)
            TextButton(
              onPressed: () => setState(() => _closedShown += _page),
              child: const Text('Muat lebih banyak'),
            ),
        ],
      ],
    );
  }
}

class _NewStepDialog extends StatefulWidget {
  const _NewStepDialog();

  @override
  State<_NewStepDialog> createState() => _NewStepDialogState();
}

class _NewStepDialogState extends State<_NewStepDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Langkah baru'),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLines: 3,
        maxLength: 200,
        decoration: const InputDecoration(
          hintText: 'Satu hal kecil yang mau kamu coba',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _text.text.trim()),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
