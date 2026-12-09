import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_client.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';

class _OfflineAdapter implements HttpClientAdapter {
  bool online = true;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (!online) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'offline',
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'data': {'id': 'memory-1', 'content': 'Cached memory'},
        'meta': {'request_id': 'req-1'},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('GET responses are cached and served when offline', () async {
    final store = MemoryJournalStore();
    final adapter = _OfflineAdapter();
    final dio = Dio(
      BaseOptions(baseUrl: 'http://sela.test', responseType: ResponseType.json),
    )..httpClientAdapter = adapter;
    final client = ApiClient(
      dio: dio,
      tokens: MemoryTokenStore(),
      baseUrl: 'http://sela.test',
      cache: store,
    );

    final online = await client.get('/memories');
    expect((((online.data as Map)['data']) as Map)['content'], 'Cached memory');

    adapter.online = false;
    final offline = await client.get('/memories');
    expect(offline.statusMessage, 'OK (cached)');
    expect(
      (((offline.data as Map)['data']) as Map)['content'],
      'Cached memory',
    );
    expect(adapter.calls, 2);
  });

  test('offline GET without a cache entry surfaces a network error', () async {
    final store = MemoryJournalStore();
    final adapter = _OfflineAdapter()..online = false;
    final dio = Dio(
      BaseOptions(baseUrl: 'http://sela.test', responseType: ResponseType.json),
    )..httpClientAdapter = adapter;
    final client = ApiClient(
      dio: dio,
      tokens: MemoryTokenStore(),
      baseUrl: 'http://sela.test',
      cache: store,
    );

    await expectLater(
      client.get('/memories'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'CONNECTION_ERROR',
        ),
      ),
    );
  });

  test('cache is not written when the store is unavailable', () async {
    final store = MemoryJournalStore(available: false);
    final adapter = _OfflineAdapter();
    final dio = Dio(
      BaseOptions(baseUrl: 'http://sela.test', responseType: ResponseType.json),
    )..httpClientAdapter = adapter;
    final client = ApiClient(
      dio: dio,
      tokens: MemoryTokenStore(),
      baseUrl: 'http://sela.test',
      cache: store,
    );

    await client.get('/memories');
    expect(await store.getCachedResponse('/memories'), isNull);

    adapter.online = false;
    await expectLater(client.get('/memories'), throwsA(isA<ApiException>()));
  });
}
