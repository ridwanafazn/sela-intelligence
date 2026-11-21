import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'insight_models.dart';

abstract class InsightRepository {
  Future<InsightPage> list({
    String period = 'all',
    String? cursor,
    int limit = 20,
  });

  Future<InsightAccepted> request({
    required String period,
    String? startDate,
    String? endDate,
    String? focus,
    String? idempotencyKey,
  });

  Future<InsightJob> job(String jobId);

  Future<InsightDetail> get(String id);

  Future<InsightDetail> feedback({
    required String id,
    required String action,
    String? note,
  });

  Future<void> delete(String id);

  Future<InsightSchedule> schedule();

  Future<InsightSchedule> updateSchedule({
    required bool enabled,
    String? cadence,
  });
}

class HttpInsightRepository implements InsightRepository {
  HttpInsightRepository(this._api);

  final ApiClient _api;
  final Uuid _uuid = const Uuid();

  @override
  Future<InsightPage> list({
    String period = 'all',
    String? cursor,
    int limit = 20,
  }) async {
    final response = await _api.get(
      '/insights',
      query: {
        'period': period,
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final items = dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(InsightListItem.fromJson)
        .toList(growable: false);
    final pagination = paginationMap(response);
    return InsightPage(
      items: items,
      nextCursor: pagination['next_cursor'] as String?,
      hasMore: pagination['has_more'] as bool? ?? false,
    );
  }

  @override
  Future<InsightAccepted> request({
    required String period,
    String? startDate,
    String? endDate,
    String? focus,
    String? idempotencyKey,
  }) async {
    final response = await _api.post(
      '/insights',
      headers: {'Idempotency-Key': idempotencyKey ?? _uuid.v4()},
      data: {
        'period': period,
        if (period == 'custom') 'start_date': startDate,
        if (period == 'custom') 'end_date': endDate,
        if (focus != null && focus.trim().isNotEmpty) 'focus': focus.trim(),
      },
    );
    return InsightAccepted.fromJson(dataMap(response));
  }

  @override
  Future<InsightJob> job(String jobId) async {
    final response = await _api.get('/insight-jobs/$jobId');
    return InsightJob.fromJson(dataMap(response));
  }

  @override
  Future<InsightDetail> get(String id) async {
    final response = await _api.get('/insights/$id');
    return InsightDetail.fromJson(dataMap(response));
  }

  @override
  Future<InsightDetail> feedback({
    required String id,
    required String action,
    String? note,
  }) async {
    final response = await _api.post(
      '/insights/$id/feedback',
      data: {
        'action': action,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    return InsightDetail.fromJson(dataMap(response));
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete('/insights/$id');
  }

  @override
  Future<InsightSchedule> schedule() async {
    final response = await _api.get('/insight-schedule');
    return InsightSchedule.fromJson(dataMap(response));
  }

  @override
  Future<InsightSchedule> updateSchedule({
    required bool enabled,
    String? cadence,
  }) async {
    final response = await _api.put(
      '/insight-schedule',
      data: {'enabled': enabled, if (enabled) 'cadence': cadence ?? 'weekly'},
    );
    return InsightSchedule.fromJson(dataMap(response));
  }
}

final insightRepositoryProvider = Provider<InsightRepository>((ref) {
  return HttpInsightRepository(ref.watch(apiClientProvider));
});
