import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/journal/journal_analysis_controller.dart';
import 'package:sela/features/journal/journal_analysis_models.dart';
import 'package:sela/features/journal/journal_analysis_repository.dart';

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

JournalAnalysis _analysis({bool stale = false}) => JournalAnalysis.fromJson({
  'id': 'a1',
  'journal_id': 'j1',
  'summary': 'Ringkasan',
  'stale': stale,
});

class _Repo implements JournalAnalysisRepository {
  JournalAnalysis? current;
  Object? getError;
  Object? requestError;
  Object? deleteError;
  var gets = 0;
  var deleted = 0;
  JournalAnalysisJob job_ = JournalAnalysisJob.fromJson({
    'job_id': 'job-1',
    'status': 'completed',
    'outcome': 'analysis_created',
    'retry_after_seconds': 1,
  });

  @override
  Future<JournalAnalysis?> get(String journalId) async {
    gets++;
    final error = getError;
    if (error is ApiException) throw error;
    return current;
  }

  @override
  Future<JournalAnalysisAccepted> request(
    String journalId, {
    String? idempotencyKey,
  }) async {
    final error = requestError;
    if (error is ApiException) throw error;
    // The new analysis is there once the job is done.
    current = _analysis();
    return const JournalAnalysisAccepted(jobId: 'job-1', retryAfterSeconds: 1);
  }

  @override
  Future<JournalAnalysisJob> job(String jobId) async => job_;

  @override
  Future<void> delete(String journalId) async {
    final error = deleteError;
    if (error is ApiException) throw error;
    deleted++;
    current = null;
  }
}

ProviderContainer _container(_Repo repo) {
  final container = ProviderContainer(
    overrides: [journalAnalysisRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(journalAnalysisProvider('j1'), (_, _) {});
  return container;
}

JournalAnalysisState _now(ProviderContainer container) =>
    container.read(journalAnalysisProvider('j1')).requireValue;

void main() {
  test('reads the analysis, or none yet', () async {
    final container = _container(_Repo());

    final state = await container.read(journalAnalysisProvider('j1').future);

    expect(state.analysis, isNull);
    expect(state.error, isNull);
  });

  test('a failed read is a message, and a reload recovers', () async {
    final repo = _Repo()
      ..getError = _offline
      ..current = _analysis();
    final container = _container(repo);

    final first = await container.read(journalAnalysisProvider('j1').future);
    expect(first.error, contains('Tidak bisa terhubung'));

    repo.getError = null;
    await container.read(journalAnalysisProvider('j1').notifier).reload();

    expect(_now(container).analysis?.id, 'a1');
    expect(_now(container).error, isNull);
    expect(_now(container).loading, isFalse);
  });

  test('asking makes an analysis and reads it', () async {
    final repo = _Repo();
    final container = _container(repo);
    await container.read(journalAnalysisProvider('j1').future);

    final result = await container
        .read(journalAnalysisProvider('j1').notifier)
        .request();

    expect(result, AnalysisRequestResult.finished);
    expect(_now(container).analysis?.id, 'a1');
    expect(_now(container).requesting, isFalse);
    expect(_now(container).statusMessage, isNull);
  });

  test('explains why a finished job made nothing', () async {
    final repo = _Repo()
      ..job_ = JournalAnalysisJob.fromJson({
        'job_id': 'job-1',
        'status': 'completed',
        'outcome': 'insufficient_evidence',
      });
    final container = _container(repo);
    await container.read(journalAnalysisProvider('j1').future);

    await container.read(journalAnalysisProvider('j1').notifier).request();

    expect(_now(container).statusMessage, contains('belum punya cukup isi'));
    expect(_now(container).requesting, isFalse);
  });

  test('a failed job says so', () async {
    final repo = _Repo()
      ..job_ = JournalAnalysisJob.fromJson({
        'job_id': 'job-1',
        'status': 'failed',
      });
    final container = _container(repo);
    await container.read(journalAnalysisProvider('j1').future);

    await container.read(journalAnalysisProvider('j1').notifier).request();

    expect(_now(container).statusMessage, 'Analisis gagal dibuat. Coba lagi.');
  });

  test('an analysis that already exists is explained', () async {
    final repo = _Repo()
      ..requestError = const ApiException(
        code: 'CONFLICT',
        message: 'exists',
        statusCode: 409,
      );
    final container = _container(repo);
    await container.read(journalAnalysisProvider('j1').future);

    await container.read(journalAnalysisProvider('j1').notifier).request();

    expect(_now(container).statusMessage, contains('sudah ada'));
    expect(_now(container).requesting, isFalse);
  });

  test('asks the screen for consent when the server wants it', () async {
    final repo = _Repo()
      ..requestError = const ApiException(
        code: 'CONSENT_REQUIRED',
        message: 'consent',
        statusCode: 403,
      );
    final container = _container(repo);
    await container.read(journalAnalysisProvider('j1').future);
    final controller = container.read(journalAnalysisProvider('j1').notifier);

    final result = await controller.request();

    expect(result, AnalysisRequestResult.needsConsent);
    expect(_now(container).statusMessage, contains('Profil > Privasi'));

    controller.consentSaved();
    expect(_now(container).statusMessage, 'Tersimpan. Minta analisis lagi.');
  });

  test('deleting clears the analysis, or says why not', () async {
    final repo = _Repo()..current = _analysis();
    final container = _container(repo);
    await container.read(journalAnalysisProvider('j1').future);
    final controller = container.read(journalAnalysisProvider('j1').notifier);

    repo.deleteError = _offline;
    expect(await controller.delete(), contains('Tidak bisa terhubung'));
    expect(_now(container).analysis, isNotNull);

    repo.deleteError = null;
    expect(await controller.delete(), isNull);
    expect(_now(container).analysis, isNull);
    expect(repo.deleted, 1);
  });
}
