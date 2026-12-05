import '../../core/api/api_exception.dart';
import 'insight_models.dart';
import 'insight_repository.dart';

/// Polls an insight job until it ends. Returns null when it is still running
/// after the last try, or when [stop] says nobody is waiting any more. An
/// error the server answered with is thrown; anything else is tried again.
Future<InsightJob?> finishInsightJob(
  InsightRepository repository,
  String jobId, {
  required bool Function() stop,
}) async {
  for (var attempt = 0; attempt < 60; attempt++) {
    if (stop()) return null;
    var wait = const Duration(seconds: 2);
    try {
      final job = await repository.job(jobId);
      if (job.finished) return job;
      wait = Duration(seconds: job.retryAfterSeconds.clamp(1, 5));
    } on ApiException {
      rethrow;
    } catch (_) {}
    if (stop()) return null;
    await Future<void>.delayed(wait);
  }
  return null;
}

/// Why a finished job produced no insight.
String insightOutcomeMessage(InsightJob job) {
  if (job.status == 'failed') return 'Insight gagal dibuat. Coba lagi.';
  return switch (job.outcome) {
    'budget_exhausted' => 'Kuota AI untuk periode ini sudah habis. Coba lagi setelah kuota direset.',
    'insufficient_evidence' =>
      'Belum ada cukup konteks untuk insight pada periode ini. Pastikan akses '
          'konteks pribadi aktif, tambahkan beberapa jurnal, atau pilih '
          'periode yang lebih panjang.',
    _ => 'Belum ada cukup konteks untuk insight.',
  };
}
