import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'journal_models.dart';

abstract class JournalRepository {
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  });

  Future<JournalEntry> get(String id);

  Future<JournalEntry> create({
    String? title,
    required String content,
    String status = 'active',
    String? entryDate,
    String? idempotencyKey,
  });

  Future<JournalEntry> update({
    required String id,
    required int version,
    String? title,
    required String content,
    required String status,
  });

  Future<void> delete({required String id, required int version});

  Future<JournalChangePage> changes({String? cursor, int limit = 100});
}

class HttpJournalRepository implements JournalRepository {
  HttpJournalRepository(this._api);

  final ApiClient _api;
  final Uuid _uuid = const Uuid();

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    final response = await _api.get(
      '/journals',
      query: {
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (status != null && status.isNotEmpty) 'status': status,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      },
    );
    final items = dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(JournalEntry.fromJson)
        .toList(growable: false);
    final pagination = paginationMap(response);
    return JournalPage(
      items: items,
      nextCursor: pagination['next_cursor'] as String?,
      hasMore: pagination['has_more'] as bool? ?? false,
    );
  }

  @override
  Future<JournalEntry> get(String id) async {
    final response = await _api.get('/journals/$id');
    return JournalEntry.fromJson(dataMap(response));
  }

  @override
  Future<JournalEntry> create({
    String? title,
    required String content,
    String status = 'active',
    String? entryDate,
    String? idempotencyKey,
  }) async {
    final response = await _api.post(
      '/journals',
      headers: {'Idempotency-Key': idempotencyKey ?? _uuid.v4()},
      data: {
        'content': content,
        'status': status,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        if (entryDate != null && entryDate.isNotEmpty) 'entry_date': entryDate,
      },
    );
    return JournalEntry.fromJson(dataMap(response));
  }

  @override
  Future<JournalEntry> update({
    required String id,
    required int version,
    String? title,
    required String content,
    required String status,
  }) async {
    final response = await _api.patch(
      '/journals/$id',
      headers: {'If-Match': '$version'},
      data: {
        'title': title?.trim() ?? '',
        'content': content,
        'status': status,
      },
    );
    return JournalEntry.fromJson(dataMap(response));
  }

  @override
  Future<void> delete({required String id, required int version}) async {
    await _api.delete('/journals/$id', headers: {'If-Match': '$version'});
  }

  @override
  Future<JournalChangePage> changes({String? cursor, int limit = 100}) async {
    final response = await _api.get(
      '/journal-changes',
      query: {
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final items = dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(JournalChange.fromJson)
        .toList(growable: false);
    final pagination = paginationMap(response);
    final body = response.data;
    final sync = body is Map<String, dynamic> ? body['sync'] : null;
    final serverTime = sync is Map<String, dynamic>
        ? DateTime.tryParse(sync['server_time'] as String? ?? '')
        : null;
    return JournalChangePage(
      items: items,
      nextCursor: pagination['next_cursor'] as String?,
      hasMore: pagination['has_more'] as bool? ?? false,
      serverTime: serverTime ?? DateTime.now().toUtc(),
    );
  }
}

final remoteJournalRepositoryProvider = Provider<JournalRepository>((ref) {
  return HttpJournalRepository(ref.watch(apiClientProvider));
});
