import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'journal_analysis_models.dart';
import 'journal_analysis_repository.dart';

/// One entry's analysis as its screen shows it, and the request for a new one.
class JournalAnalysisState {
  const JournalAnalysisState({
    this.analysis,
    this.loading = false,
    this.requesting = false,
    this.error,
    this.statusMessage,
  });

  final JournalAnalysis? analysis;

  /// The analysis is being read again, so the screen shows a spinner.
  final bool loading;

  /// A new analysis is being made. [statusMessage] says how far it got, or why
  /// it did not come out.
  final bool requesting;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;
  final String? statusMessage;

  JournalAnalysisState copyWith({
    JournalAnalysis? analysis,
    bool clearAnalysis = false,
    bool? loading,
    bool? requesting,
    String? error,
    bool clearError = false,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return JournalAnalysisState(
      analysis: clearAnalysis ? null : (analysis ?? this.analysis),
      loading: loading ?? this.loading,
      requesting: requesting ?? this.requesting,
      error: clearError ? null : (error ?? this.error),
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

/// How a request for an analysis ended, for the screen to act on.
enum AnalysisRequestResult {
  /// Done, or it ended with a message already in the state.
  finished,

  /// The server keeps AI closed until age and terms are agreed.
  needsConsent,
}

/// Dropped with the screen, per entry id, so one person's analysis is never
/// kept for the next person to sign in on this phone.
final journalAnalysisProvider = AsyncNotifierProvider.autoDispose
    .family<JournalAnalysisController, JournalAnalysisState, String>(
      JournalAnalysisController.new,
    );

class JournalAnalysisController extends AsyncNotifier<JournalAnalysisState> {
  JournalAnalysisController(this.journalId);

  final String journalId;

  JournalAnalysisRepository get _repo =>
      ref.read(journalAnalysisRepositoryProvider);

  @override
  Future<JournalAnalysisState> build() async {
    try {
      return JournalAnalysisState(analysis: await _repo.get(journalId));
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return JournalAnalysisState(error: error.userMessage);
    } catch (_) {
      return const JournalAnalysisState(error: 'Tidak bisa memuat analisis.');
    }
  }

  JournalAnalysisState get _current => state.requireValue;

  /// Reads the analysis again, for the retry and after a new one is made.
  Future<void> reload() async {
    if (!state.hasValue) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(_current.copyWith(loading: true, clearError: true));
    try {
      final analysis = await _repo.get(journalId);
      if (!ref.mounted) return;
      state = AsyncData(
        analysis == null
            ? _current.copyWith(loading: false, clearAnalysis: true)
            : _current.copyWith(loading: false, analysis: analysis),
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(_current.copyWith(loading: false));
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } catch (_) {
      if (ref.mounted) {
        state = AsyncData(
          _current.copyWith(
            loading: false,
            error: 'Tidak bisa memuat analisis.',
          ),
        );
      }
    }
  }

  void _status(String? message, {bool? requesting}) {
    if (!ref.mounted || !state.hasValue) return;
    state = AsyncData(
      message == null
          ? _current.copyWith(clearStatus: true, requesting: requesting)
          : _current.copyWith(statusMessage: message, requesting: requesting),
    );
  }

  /// Asks for an analysis and waits for it.
  Future<AnalysisRequestResult> request() async {
    if (!state.hasValue || _current.requesting) {
      return AnalysisRequestResult.finished;
    }
    _status('Menyiapkan analisis...', requesting: true);
    try {
      final accepted = await _repo.request(journalId);
      if (!ref.mounted) return AnalysisRequestResult.finished;
      _status('Menganalisis jurnal...');
      await _poll(accepted.jobId);
    } on ApiException catch (error) {
      _status(
        error.isConflict
            ? 'Analisis untuk jurnal ini sudah ada, atau jurnalnya belum diterbitkan.'
            : error.userMessage,
        requesting: false,
      );
      if (error.isConsentRequired) return AnalysisRequestResult.needsConsent;
    } catch (_) {
      _status('Tidak bisa meminta analisis.', requesting: false);
    }
    return AnalysisRequestResult.finished;
  }

  Future<void> _poll(String jobId) async {
    for (var attempt = 0; attempt < 60; attempt++) {
      if (!ref.mounted) return;
      try {
        final job = await _repo.job(jobId);
        if (!ref.mounted) return;
        if (job.status == 'completed') {
          _status(null, requesting: false);
          if (job.outcome == 'analysis_created') {
            await reload();
          } else {
            _status(switch (job.outcome) {
              'budget_exhausted' => 'Kuota AI untuk periode ini sudah habis. Coba lagi setelah kuota direset.',
              'journal_changed' => 'Jurnal sudah berubah atau dihapus. Minta analisis baru dari jurnal yang tersimpan.',
              'insufficient_evidence' => 'Jurnal ini belum punya cukup isi untuk dianalisis. Tambahkan lebih banyak detail, lalu coba lagi.',
              _ => 'Belum ada cukup konteks untuk analisis.',
            });
          }
          return;
        }
        if (job.status == 'failed') {
          _status('Analisis gagal dibuat. Coba lagi.', requesting: false);
          return;
        }
        await Future<void>.delayed(
          Duration(seconds: job.retryAfterSeconds.clamp(1, 5)),
        );
      } on ApiException catch (error) {
        _status(error.userMessage, requesting: false);
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    _status(
      'Analisis masih diproses. Muat ulang sebentar lagi.',
      requesting: false,
    );
  }

  /// The screen says so after the person agreed to the terms.
  void consentSaved() => _status('Tersimpan. Minta analisis lagi.');

  /// Deletes the analysis. Null when it is gone; otherwise the message.
  Future<String?> delete() async {
    try {
      await _repo.delete(journalId);
      if (ref.mounted && state.hasValue) {
        state = AsyncData(_current.copyWith(clearAnalysis: true));
      }
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    }
  }
}
