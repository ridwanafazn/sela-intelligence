import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import 'journal_analysis_models.dart';
import 'journal_analysis_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class JournalAnalysisScreen extends ConsumerStatefulWidget {
  const JournalAnalysisScreen({super.key, required this.journalId});

  final String journalId;

  @override
  ConsumerState<JournalAnalysisScreen> createState() =>
      _JournalAnalysisScreenState();
}

class _JournalAnalysisScreenState extends ConsumerState<JournalAnalysisScreen> {
  JournalAnalysis? _analysis;
  bool _loading = true;
  bool _requesting = false;
  String? _error;
  String? _statusMessage;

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
      final analysis = await ref
          .read(journalAnalysisRepositoryProvider)
          .get(widget.journalId);
      if (mounted) {
        setState(() => _analysis = analysis);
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
        setState(() => _error = 'Tidak bisa memuat analisis.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _request() async {
    setState(() {
      _requesting = true;
      _statusMessage = 'Menyiapkan analisis...';
    });
    try {
      final accepted = await ref
          .read(journalAnalysisRepositoryProvider)
          .request(widget.journalId);
      if (!mounted) {
        return;
      }
      setState(() => _statusMessage = 'Menganalisis jurnal...');
      await _poll(accepted.jobId);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _requesting = false;
        _statusMessage = error.userMessage;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _requesting = false;
          _statusMessage = 'Tidak bisa meminta analisis.';
        });
      }
    }
  }

  Future<void> _poll(String jobId) async {
    final repository = ref.read(journalAnalysisRepositoryProvider);
    for (var attempt = 0; attempt < 60; attempt++) {
      if (!mounted) {
        return;
      }
      try {
        final job = await repository.job(jobId);
        if (!mounted) {
          return;
        }
        if (job.status == 'completed') {
          setState(() {
            _requesting = false;
            _statusMessage = null;
          });
          if (job.outcome == 'analysis_created') {
            await _load();
          } else {
            setState(() {
              _statusMessage = switch (job.outcome) {
                'budget_exhausted' => 'Kuota AI untuk periode ini sudah habis. Coba lagi setelah kuota direset.',
                'journal_changed' => 'Jurnal sudah berubah atau dihapus. Minta analisis baru dari jurnal yang tersimpan.',
                'insufficient_evidence' => 'Jurnal ini belum punya cukup isi untuk dianalisis. Tambahkan lebih banyak detail, lalu coba lagi.',
                _ => 'Belum ada cukup konteks untuk analisis.',
              };
            });
          }
          return;
        }
        if (job.status == 'failed') {
          setState(() {
            _requesting = false;
            _statusMessage = 'Analisis gagal dibuat. Coba lagi.';
          });
          return;
        }
        await Future<void>.delayed(
          Duration(seconds: job.retryAfterSeconds.clamp(1, 5)),
        );
      } on ApiException catch (error) {
        if (mounted) {
          setState(() {
            _requesting = false;
            _statusMessage = error.userMessage;
          });
        }
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    if (mounted) {
      setState(() {
        _requesting = false;
        _statusMessage = 'Analisis masih diproses. Muat ulang sebentar lagi.';
      });
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus analisis?'),
        content: const Text(
          'Analisis akan dihapus. Jurnal aslinya tidak berubah.',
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
    try {
      await ref
          .read(journalAnalysisRepositoryProvider)
          .delete(widget.journalId);
      if (mounted) {
        setState(() => _analysis = null);
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final analysis = _analysis;
    final canRequest = !_requesting && (analysis == null || analysis.stale);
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
                    const SizedBox(width: 12),
                    Text('Analisis jurnal', style: theme.textTheme.titleLarge),
                    const Spacer(),
                    if (analysis != null)
                      SoftIconButton(
                        icon: AppIcons.delete,
                        tooltip: 'Hapus analisis',
                        danger: true,
                        onPressed: _requesting ? null : _delete,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: EmptyState(
                          icon: AppIcons.cloudOff,
                          title: 'Tidak bisa memuat analisis',
                          message: _error!,
                          action: OutlinedButton(
                            onPressed: _load,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 40),
                        children: [
                          if (analysis == null)
                            const EmptyState(
                              icon: AppIcons.sparkle,
                              title: 'Belum ada analisis',
                              message: 'Minta SELA membaca satu jurnal ini dan merangkum pola, pertanyaan, serta arah refleksi yang muncul.',
                            )
                          else ...[
                            if (analysis.stale)
                              SoftCard(
                                color: AppColors.accentSoft,
                                shadow: false,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      AppIcons.history,
                                      color: AppColors.warning,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Jurnal ini sudah berubah sejak analisis dibuat. '
                                        'Minta analisis baru untuk versi terbaru.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(height: 1.45),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (analysis.stale) const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                StatusChip(
                                  label: _confidenceLabel(
                                    analysis.confidenceLabel,
                                  ),
                                  icon: AppIcons.insightsSelected,
                                  color: _confidenceColor(
                                    analysis.confidenceLabel,
                                  ),
                                  background: _confidenceColor(
                                    analysis.confidenceLabel,
                                  ).withValues(alpha: 0.12),
                                ),
                                StatusChip(
                                  label:
                                      'Versi ${analysis.journalVersion}/${analysis.currentJournalVersion}',
                                  color: AppColors.primary,
                                  background: AppColors.primaryContainer,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              analysis.summary,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 20),
                            _Section(
                              title: 'Observasi',
                              body: analysis.observation,
                            ),
                            _Section(
                              title: 'Interpretasi',
                              body: analysis.interpretation,
                            ),
                            if (analysis.hypothesis != null)
                              _Section(
                                title: 'Hipotesis',
                                body: analysis.hypothesis!,
                              ),
                            SoftCard(
                              color: AppColors.violetSoft,
                              shadow: false,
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
                                    analysis.reflectionQuestion,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(height: 1.5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            for (final evidence in analysis.evidence)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: SoftCard(
                                  padding: const EdgeInsets.all(14),
                                  shadow: false,
                                  border: true,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        AppIcons.journal,
                                        size: 17,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          evidence.note,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(height: 1.45),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                          if (_statusMessage != null) ...[
                            const SizedBox(height: 12),
                            SoftCard(
                              color: AppColors.accentSoft,
                              shadow: false,
                              child: Row(
                                children: [
                                  if (_requesting)
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  else
                                    const Icon(
                                      AppIcons.info,
                                      size: 18,
                                      color: AppColors.warning,
                                    ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _statusMessage!,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(height: 1.4),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          GradientButton(
                            label: _requesting
                                ? 'Menganalisis...'
                                : analysis == null
                                ? 'Minta analisis'
                                : 'Minta analisis terbaru',
                            icon: AppIcons.sparkle,
                            loading: _requesting,
                            onPressed: canRequest ? _request : null,
                          ),
                          if (analysis != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Analisis tidak mengubah jurnal aslimu.',
                              textAlign: TextAlign.center,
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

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
