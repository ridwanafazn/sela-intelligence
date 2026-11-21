import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'memory_models.dart';

abstract class MemoryRepository {
  Future<MemoryPage> list({
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  });

  Future<MemoryDetail> get(String id);

  Future<MemoryDetail> feedback({
    required String id,
    required String action,
    String? correctedContent,
  });

  Future<void> delete(String id);

  Future<MemoryConsent> consent();

  Future<MemoryConsent> updateConsent(bool granted);
}

class HttpMemoryRepository implements MemoryRepository {
  HttpMemoryRepository(this._api);

  final ApiClient _api;

  @override
  Future<MemoryPage> list({
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  }) async {
    final response = await _api.get(
      '/memories',
      query: {
        'status': status,
        'limit': limit,
        if (category != null && category.trim().isNotEmpty)
          'category': category.trim(),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final items = dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(MemoryItem.fromJson)
        .toList(growable: false);
    final pagination = paginationMap(response);
    return MemoryPage(
      items: items,
      nextCursor: pagination['next_cursor'] as String?,
      hasMore: pagination['has_more'] as bool? ?? false,
    );
  }

  @override
  Future<MemoryDetail> get(String id) async {
    final response = await _api.get('/memories/$id');
    return MemoryDetail.fromJson(dataMap(response));
  }

  @override
  Future<MemoryDetail> feedback({
    required String id,
    required String action,
    String? correctedContent,
  }) async {
    final response = await _api.post(
      '/memories/$id/feedback',
      data: {
        'action': action,
        if (correctedContent != null && correctedContent.trim().isNotEmpty)
          'corrected_content': correctedContent.trim(),
      },
    );
    return MemoryDetail.fromJson(dataMap(response));
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete('/memories/$id');
  }

  @override
  Future<MemoryConsent> consent() async {
    final response = await _api.get('/memory-consent');
    return MemoryConsent.fromJson(dataMap(response));
  }

  @override
  Future<MemoryConsent> updateConsent(bool granted) async {
    final response = await _api.put(
      '/memory-consent',
      data: {'granted': granted},
    );
    return MemoryConsent.fromJson(dataMap(response));
  }
}

final memoryRepositoryProvider = Provider<MemoryRepository>((ref) {
  return HttpMemoryRepository(ref.watch(apiClientProvider));
});
