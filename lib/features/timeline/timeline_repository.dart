import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'timeline_models.dart';

abstract class TimelineRepository {
  Future<List<LifeMoment>> list();

  Future<void> create(MomentDraft draft);

  Future<void> update(String id, MomentDraft draft);

  Future<void> delete(String id);

  /// What SELA may read to fill the line. Null when the server does not fill.
  Future<FillOverview?> sources();

  /// Asks SELA to fill the line; the server does so at most once a week.
  Future<FillOverview?> fill();

  Future<void> setSources({
    required bool journals,
    required bool chats,
    required bool habits,
  });
}

class HttpTimelineRepository implements TimelineRepository {
  HttpTimelineRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<LifeMoment>> list() async {
    final response = await _api.get('/life-moments');
    return dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(LifeMoment.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> create(MomentDraft draft) async {
    await _api.post('/life-moments', data: draft.toJson());
  }

  @override
  Future<void> update(String id, MomentDraft draft) async {
    await _api.put('/life-moments/$id', data: draft.toJson());
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete('/life-moments/$id');
  }

  @override
  Future<FillOverview?> sources() async =>
      FillOverview.fromJson(dataMap(await _api.get('/life-moment-sources')));

  @override
  Future<FillOverview?> fill() async =>
      FillOverview.fromJson(dataMap(await _api.post('/life-moments/refresh')));

  @override
  Future<void> setSources({
    required bool journals,
    required bool chats,
    required bool habits,
  }) async {
    await _api.put(
      '/life-moment-sources',
      data: {'journals': journals, 'chats': chats, 'habits': habits},
    );
  }
}

final timelineRepositoryProvider = Provider<TimelineRepository>(
  (ref) => HttpTimelineRepository(ref.watch(apiClientProvider)),
);
