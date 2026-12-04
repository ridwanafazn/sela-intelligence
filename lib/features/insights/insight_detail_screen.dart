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
import 'insight_models.dart';
import 'insight_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class InsightDetailScreen extends ConsumerStatefulWidget {
  const InsightDetailScreen({super.key, required this.insightId});

  final String insightId;

  @override
  ConsumerState<InsightDetailScreen> createState() =>
      _InsightDetailScreenState();
}

class _InsightDetailScreenState extends ConsumerState<InsightDetailScreen> {
  InsightDetail? _insight;
  bool _loading = true;
  bool _working = false;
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
      final insight = await ref
          .read(insightRepositoryProvider)
          .get(widget.insightId);
      if (mounted) {
        setState(() => _insight = insight);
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
        setState(() => _error = 'Tidak bisa memuat insight.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _feedback(String action, {String? note}) async {
    if (_working) {
      return;
    }
    setState(() => _working = true);
    try {
      final updated = await ref
          .read(insightRepositoryProvider)
          .feedback(id: widget.insightId, action: action, note: note);
      if (!mounted) {
        return;
      }
      setState(() => _insight = updated);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_feedbackMessage(action))));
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

  String _feedbackMessage(String action) {
    return switch (action) {
      'confirm' => 'Insight ditandai sesuai.',
      'correct' => 'Koreksi tersimpan.',
      _ => 'Insight ditolak.',
    };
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
    setState(() => _working = true);
    try {
      await ref.read(insightRepositoryProvider).delete(widget.insightId);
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
    final insight = _insight;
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
                    const Spacer(),
                    if (insight != null)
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
                    : insight == null
                    ? const Center(child: Text('Insight tidak ditemukan.'))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                        children: [
                          Text(
                            insight.title,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _periodLabel(insight),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: StatusChip(
                              label: _confidenceLabel(insight.confidenceLabel),
                              icon: AppIcons.insightsSelected,
                              color: _confidenceColor(insight.confidenceLabel),
                              background: _confidenceColor(
                                insight.confidenceLabel,
                              ).withValues(alpha: 0.12),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            insight.summary,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text('Sumber', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 12),
                          _EvidenceThread(insight.evidence),
                          const SizedBox(height: 20),
                          _DetailSection(
                            title: 'Observasi',
                            body: insight.observation,
                          ),
                          _DetailSection(
                            title: 'Interpretasi',
                            body: insight.interpretation,
                          ),
                          if (insight.hypothesis != null)
                            _DetailSection(
                              title: 'Hipotesis',
                              body: insight.hypothesis!,
                            ),
                          SoftCard(
                            color: AppColors.violetSoft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pertanyaan untukmu',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  insight.reflectionQuestion,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          const SizedBox(height: 14),
                          Text(
                            'Bagaimana insight ini terasa?',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _working
                                    ? null
                                    : () => _feedback('confirm'),
                                icon: const Icon(AppIcons.check, size: 16),
                                label: const Text('Sesuai'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _working ? null : _correct,
                                icon: const Icon(AppIcons.edit, size: 16),
                                label: const Text('Koreksi'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _working
                                    ? null
                                    : () => _feedback('reject'),
                                icon: const Icon(AppIcons.close, size: 16),
                                label: const Text('Tolak'),
                              ),
                            ],
                          ),
                          if (insight.feedback.status != 'none') ...[
                            const SizedBox(height: 10),
                            Text(
                              'Tanggapan terakhir: ${_feedbackStatus(insight.feedback.status)}',
                              style: theme.textTheme.labelSmall?.copyWith(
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

/// The writing behind an insight, oldest first, strung on one line.
class _EvidenceThread extends StatelessWidget {
  const _EvidenceThread(this.evidence);

  final List<InsightEvidence> evidence;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = [...evidence]
      ..sort(
        (a, b) => (a.sourceDate ?? DateTime(9999)).compareTo(
          b.sourceDate ?? DateTime(9999),
        ),
      );
    return Column(
      children: [
        for (final (index, item) in items.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 14,
                  child: Column(
                    children: [
                      const SizedBox(height: 3),
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface,
                          border: Border.all(
                            color: item.sourceDeleted
                                ? AppColors.outline
                                : AppColors.primary,
                            width: 3.5,
                          ),
                        ),
                      ),
                      if (index < items.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: AppColors.primaryContainer,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [
                            if (item.sourceDate != null)
                              DateFormat(
                                'EEEE, d MMM',
                                'id_ID',
                              ).format(item.sourceDate!),
                            if (item.sourceType == 'memory') 'Memory',
                            if (item.sourceType == 'message') 'Percakapan',
                            if (item.sourceDate == null &&
                                item.sourceType == 'journal')
                              'Jurnal',
                          ].join(' \u00b7 '),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.sourceDeleted
                              ? 'Sumber telah dihapus.'
                              : item.note,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                            color: item.sourceDeleted ? AppColors.muted : null,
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
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          Text(body, style: theme.textTheme.bodyMedium?.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}
