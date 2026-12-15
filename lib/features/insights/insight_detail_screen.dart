import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/compact_toggle.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import '../companion/companion_draft.dart';
import '../companion/reference_list.dart';
import '../steps/step_controller.dart';
import '../steps/step_models.dart';
import 'insight_detail_controller.dart';
import 'insight_models.dart';

import 'package:sela/app/theme/app_icons.dart';

class InsightDetailScreen extends ConsumerStatefulWidget {
  const InsightDetailScreen({super.key, required this.insightId});

  final String insightId;

  @override
  ConsumerState<InsightDetailScreen> createState() =>
      _InsightDetailScreenState();
}

class _InsightDetailScreenState extends ConsumerState<InsightDetailScreen> {
  bool _answering = false;

  InsightDetailController get _controller =>
      ref.read(insightDetailProvider(widget.insightId).notifier);

  Future<void> _feedback(String action, {String? note}) async {
    final message = await _controller.feedback(action, note: note);
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _correct() async {
    final controller = TextEditingController();
    String? localError;
    final note = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Koreksi insight'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Apa yang perlu dikoreksi? Catatan ini membantu SELA memahami konteksmu.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Tulis koreksi...'),
              ),
              if (localError != null) ...[
                const SizedBox(height: 8),
                Text(
                  localError!,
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
                if (controller.text.trim().isEmpty) {
                  setState(() => localError = 'Catatan koreksi wajib diisi.');
                  return;
                }
                Navigator.pop(context, controller.text.trim());
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (note != null) {
      await _feedback('correct', note: note);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus insight?'),
        content: const Text(
          'Insight ini akan dihapus. Jurnal dan memory aslinya tidak berubah.',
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
    final error = await _controller.delete();
    if (!mounted) {
      return;
    }
    if (error == null) {
      context.pop(true);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _discuss(InsightDetail insight) {
    ref
        .read(companionDraftProvider.notifier)
        .suggest('Aku mau bahas insight "${insight.title}".');
    context.go('/companion');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(insightDetailProvider(widget.insightId));
    final loading = async.isLoading;
    final state = async.value ?? const InsightDetailState();
    final insight = state.insight;
    final error = state.error;
    final working = state.working;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              onBack: () => context.pop(),
              center: const Text('Insight'),
              actions: [
                if (insight == null)
                  const SizedBox(width: 48)
                else
                  SoftIconButton(
                    icon: AppIcons.delete,
                    tooltip: 'Hapus',
                    danger: true,
                    onPressed: working ? null : _delete,
                  ),
              ],
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                  ? Center(
                      child: SoftCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(error, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _controller.reload,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : insight == null
                  ? const Center(child: Text('Insight tidak ditemukan.'))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                      children: [
                        Text(
                          insight.title,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusChip(
                              label: _confidenceLabel(insight.confidenceLabel),
                              color: _confidenceColor(insight.confidenceLabel),
                              background: _confidenceColor(
                                insight.confidenceLabel,
                              ).withValues(alpha: 0.12),
                            ),
                            Text(
                              _periodLabel(insight),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(insight.summary, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 12),
                        _Evidence(insight.evidence),
                        if (insight.observation.trim().isNotEmpty)
                          _DetailSection(
                            title: 'Observasi',
                            body: insight.observation,
                          ),
                        _DetailSection(
                          title: 'Tafsiran',
                          body: insight.interpretation,
                          note: 'Ini tafsiran, bukan fakta.',
                        ),
                        if (insight.lens != null) _Lens(insight.lens!),
                        if (insight.hypothesis != null)
                          _DetailSection(
                            title: 'Hipotesis',
                            body: insight.hypothesis!,
                          ),
                        _DetailSection(
                          title: 'Untuk dipikirkan',
                          body: insight.reflectionQuestion,
                        ),
                        if (insight.efforts.isNotEmpty)
                          _Efforts(
                            insightId: insight.id,
                            efforts: insight.efforts,
                          ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: CompactToggle(
                            label: insight.feedback.status == 'none'
                                ? 'Beri tanggapan'
                                : 'Tanggapan: ${_feedbackStatus(insight.feedback.status)}',
                            open: _answering,
                            onTap: () =>
                                setState(() => _answering = !_answering),
                          ),
                        ),
                        if (_answering)
                          Row(
                            children: [
                              for (final (label, action, status) in const [
                                ('Sesuai', 'confirm', 'confirmed'),
                                ('Koreksi', 'correct', 'corrected'),
                                ('Tolak', 'reject', 'rejected'),
                              ]) ...[
                                if (action != 'confirm')
                                  const SizedBox(width: 8),
                                Expanded(
                                  child: _FeedbackButton(
                                    label: label,
                                    chosen: insight.feedback.status == status,
                                    onPressed: working
                                        ? null
                                        : action == 'correct'
                                        ? _correct
                                        : () => _feedback(action),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        const SizedBox(height: 12),
                        GradientButton(
                          label: 'Bahas dengan Companion',
                          onPressed: () => _discuss(insight),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _periodLabel(InsightDetail insight) {
    final period = switch (insight.generationType) {
      'weekly' => 'Insight mingguan',
      'monthly' => 'Insight bulanan',
      _ => 'Insight',
    };
    final start = DateTime.tryParse(insight.periodStart ?? '');
    final end = DateTime.tryParse(insight.periodEnd ?? '');
    if (start == null || end == null) {
      return period;
    }
    final sameMonth = start.year == end.year && start.month == end.month;
    final range = sameMonth
        ? '${start.day}\u2013${DateFormat('d MMMM yyyy', 'id_ID').format(end)}'
        : '${DateFormat('d MMM', 'id_ID').format(start)} \u2013 '
              '${DateFormat('d MMMM yyyy', 'id_ID').format(end)}';
    return '$period \u00b7 $range';
  }

  String _feedbackStatus(String value) {
    return switch (value) {
      'confirmed' => 'sesuai',
      'corrected' => 'dikoreksi',
      'rejected' => 'ditolak',
      _ => 'belum ada',
    };
  }

  String _confidenceLabel(String value) {
    return switch (value) {
      'strong' => 'Keyakinan kuat',
      'moderate' => 'Keyakinan sedang',
      _ => 'Keyakinan terbatas',
    };
  }

  Color _confidenceColor(String value) {
    return switch (value) {
      'strong' => AppColors.success,
      'moderate' => AppColors.primary,
      _ => AppColors.warning,
    };
  }
}

/// The writing behind an insight, oldest first.
/// The theory behind the insight, with its reading closed until asked for.
class _Lens extends StatefulWidget {
  const _Lens(this.lens);

  final InsightLens lens;

  @override
  State<_Lens> createState() => _LensState();
}

class _LensState extends State<_Lens> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final references = widget.lens.references;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DetailSection(title: 'Teori terkait', body: widget.lens.text),
        if (references.isNotEmpty)
          CompactToggle(
            label: 'Bacaan (${references.length})',
            open: _open,
            onTap: () => setState(() => _open = !_open),
          ),
        if (_open) ReferenceList(references: references),
      ],
    );
  }
}

class _Evidence extends StatefulWidget {
  const _Evidence(this.evidence);

  final List<InsightEvidence> evidence;

  @override
  State<_Evidence> createState() => _EvidenceState();
}

class _EvidenceState extends State<_Evidence> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.evidence.isEmpty) return const SizedBox.shrink();
    final toggle = Align(
      alignment: Alignment.centerLeft,
      child: CompactToggle(
        label: 'Sumber (${widget.evidence.length})',
        open: _open,
        onTap: () => setState(() => _open = !_open),
      ),
    );
    if (!_open) return toggle;
    final items = [...widget.evidence]
      ..sort(
        (a, b) => (a.sourceDate ?? DateTime(9999)).compareTo(
          b.sourceDate ?? DateTime(9999),
        ),
      );
    final card = SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in items)
            InkWell(
              onTap: item.sourceType == 'journal' && !item.sourceDeleted
                  ? () => context.push('/journal/${item.sourceId}')
                  : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: MediaQuery.textScalerOf(context).scale(66),
                        child: Text(
                          item.sourceType == 'memory'
                              ? 'Memory'
                              : item.sourceType == 'message'
                              ? 'Percakapan'
                              : item.sourceDate == null
                              ? 'Jurnal'
                              : DateFormat(
                                  'd MMM',
                                  'id_ID',
                                ).format(item.sourceDate!),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          item.sourceDeleted
                              ? 'Sumber telah dihapus.'
                              : item.note,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: item.sourceDeleted ? AppColors.muted : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [toggle, card],
    );
  }
}

/// What could be tried, each one a tap away from "Langkahku".
class _Efforts extends ConsumerWidget {
  const _Efforts({required this.insightId, required this.efforts});

  final String insightId;
  final List<String> efforts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final kept = {
      for (final step in ref.watch(stepsProvider).value ?? const <SavedStep>[])
        if (step.isOpen) step.text.toLowerCase(),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SoftCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Yang bisa dicoba', style: theme.textTheme.titleMedium),
            for (final effort in efforts) ...[
              const SizedBox(height: 8),
              Text(effort, style: theme.textTheme.bodyMedium),
              Align(
                alignment: Alignment.centerLeft,
                child: kept.contains(effort.toLowerCase())
                    ? TextButton(
                        onPressed: () => context.push('/steps'),
                        child: const Text('Tersimpan di Langkahku'),
                      )
                    : TextButton(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final error = await ref
                              .read(stepsProvider.notifier)
                              .add(effort, insightId: insightId);
                          if (error != null) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(error)),
                            );
                          }
                        },
                        child: const Text('Simpan sebagai langkah'),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.body, this.note});

  final String title;
  final String body;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SoftCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(body, style: theme.textTheme.bodyMedium),
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(note!, style: theme.textTheme.labelSmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// None is chosen until the user chooses.
class _FeedbackButton extends StatelessWidget {
  const _FeedbackButton({
    required this.label,
    required this.chosen,
    required this.onPressed,
  });

  final String label;
  final bool chosen;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 6);
    final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return Semantics(
      selected: chosen,
      child: chosen
          ? FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.deep,
                padding: padding,
              ),
              onPressed: onPressed,
              child: child,
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(padding: padding),
              onPressed: onPressed,
              child: child,
            ),
    );
  }
}
