import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'journal_analysis_models.dart';

abstract class JournalAnalysisRepository {
  Future<JournalAnalysis?> get(String journalId);

  Future<JournalAnalysisAccepted> request(
    String journalId, {
    String? idempotencyKey,
  });

  Future<JournalAnalysisJob> job(String jobId);

  Future<void> delete(String journalId);
}

class HttpJournalAnalysisRepository implements JournalAnalysisRepository {
  HttpJournalAnalysisRepository(this._api);

  final ApiClient _api;
  final Uuid _uuid = const Uuid();

  @override
  Future<JournalAnalysis?> get(String journalId) async {
    try {
      final response = await _api.get('/journals/$journalId/analysis');
      return JournalAnalysis.fromJson(dataMap(response));
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<JournalAnalysisAccepted> request(
    String journalId, {
    String? idempotencyKey,
  }) async {
    final response = await _api.post(
      '/journals/$journalId/analysis',
      headers: {'Idempotency-Key': idempotencyKey ?? _uuid.v4()},
    );
    return JournalAnalysisAccepted.fromJson(dataMap(response));
  }

  @override
  Future<JournalAnalysisJob> job(String jobId) async {
    final response = await _api.get('/journal-analysis-jobs/$jobId');
    return JournalAnalysisJob.fromJson(dataMap(response));
  }

  @override
  Future<void> delete(String journalId) async {
    await _api.delete('/journals/$journalId/analysis');
  }
}

final journalAnalysisRepositoryProvider = Provider<JournalAnalysisRepository>(
  (ref) => HttpJournalAnalysisRepository(ref.watch(apiClientProvider)),
);
