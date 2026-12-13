import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_envelope.dart';
import '../../core/api/api_client.dart';
import '../../core/providers.dart';
import 'step_models.dart';

abstract class StepRepository {
  Future<List<SavedStep>> list();

  Future<SavedStep> create(String text, {String? insightId});

  Future<SavedStep> update(
    String id, {
    String? status,
    String? note,
    bool later = false,
  });

  Future<void> delete(String id);
}

class HttpStepRepository implements StepRepository {
  HttpStepRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<SavedStep>> list() async {
    final response = await _api.get('/steps');
    return dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(SavedStep.fromJson)
        .toList(growable: false);
  }

  @override
  Future<SavedStep> create(String text, {String? insightId}) async {
    final response = await _api.post(
      '/steps',
      data: {'text': text, 'insight_id': ?insightId},
    );
    return SavedStep.fromJson(dataMap(response));
  }

  @override
  Future<SavedStep> update(
    String id, {
    String? status,
    String? note,
    bool later = false,
  }) async {
    final response = await _api.patch(
      '/steps/$id',
      data: {'status': ?status, 'note': ?note, if (later) 'later': true},
    );
    return SavedStep.fromJson(dataMap(response));
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete('/steps/$id');
  }
}

final stepRepositoryProvider = Provider<StepRepository>(
  (ref) => HttpStepRepository(ref.watch(apiClientProvider)),
);
