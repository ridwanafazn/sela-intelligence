// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/auth_models.dart';
import '../auth/token_store.dart';
import '../offline/read_cache.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({
    required Dio dio,
    required TokenStore tokens,
    required String baseUrl,
    ReadCache? cache,
  }) : _dio = dio,
       _tokens = tokens,
       _baseUrl = baseUrl,
       _cache = cache,
       _refreshDio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 10),
           receiveTimeout: const Duration(seconds: 30),
           contentType: Headers.jsonContentType,
           responseType: ResponseType.json,
         ),
       );

  final Dio _dio;
  final Dio _refreshDio;
  final TokenStore _tokens;
  final String _baseUrl;
  final ReadCache? _cache;
  Future<bool>? _refreshInFlight;

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) {
    return _send('GET', path, query: query, headers: headers);
  }

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    Map<String, String>? headers,
    CancelToken? cancelToken,
  }) {
    return _send(
      'POST',
      path,
      data: data,
      headers: headers,
      cancelToken: cancelToken,
    );
  }

  Future<Response<dynamic>> patch(
    String path, {
    Object? data,
    Map<String, String>? headers,
  }) {
    return _send('PATCH', path, data: data, headers: headers);
  }

  Future<Response<dynamic>> put(
    String path, {
    Object? data,
    Map<String, String>? headers,
  }) {
    return _send('PUT', path, data: data, headers: headers);
  }

  Future<Response<dynamic>> delete(
    String path, {
    Object? data,
    Map<String, String>? headers,
  }) {
    return _send('DELETE', path, data: data, headers: headers);
  }

  Future<Response<dynamic>> _send(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
    bool allowRefresh = true,
    CancelToken? cancelToken,
  }) async {
    final pair = await _tokens.read();
    final mergedHeaders = <String, String>{
      ...?headers,
      if (pair != null && pair.accessToken.isNotEmpty)
        'Authorization': 'Bearer ${pair.accessToken}',
    };

    try {
      final response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method, headers: mergedHeaders),
        cancelToken: cancelToken,
      );
      await _writeCache(method, path, query, response.data);
      return response;
    } on DioException catch (error) {
      final cached = await _cachedFallback(method, path, query, error);
      if (cached != null) {
        return cached;
      }
      if (error.response?.statusCode == 401 &&
          allowRefresh &&
          !path.startsWith('/auth/')) {
        final refreshed = await _refresh();
        if (refreshed) {
          final retryPair = await _tokens.read();
          final retryHeaders = <String, String>{
            ...?headers,
            if (retryPair != null && retryPair.accessToken.isNotEmpty)
              'Authorization': 'Bearer ${retryPair.accessToken}',
          };
          try {
            final response = await _dio.request<dynamic>(
              path,
              data: data,
              queryParameters: query,
              options: Options(method: method, headers: retryHeaders),
              cancelToken: cancelToken,
            );
            await _writeCache(method, path, query, response.data);
            return response;
          } on DioException catch (retryError) {
            final retryCached = await _cachedFallback(
              method,
              path,
              query,
              retryError,
            );
            if (retryCached != null) {
              return retryCached;
            }
            if (retryError.response?.statusCode == 401) {
              await _tokens.clear();
            }
            throw ApiException.fromDio(retryError);
          }
        }

        await _tokens.clear();
      }
      throw ApiException.fromDio(error);
    }
  }

  Future<Response<dynamic>?> _cachedFallback(
    String method,
    String path,
    Map<String, dynamic>? query,
    DioException error,
  ) async {
    if (method != 'GET' || !_isNetworkFailure(error) || !_isCacheable(path)) {
      return null;
    }
    final cached = await _readCache(path, query);
    if (cached == null) {
      return null;
    }
    return Response<dynamic>(
      requestOptions: error.requestOptions,
      data: cached,
      statusCode: 200,
      statusMessage: 'OK (cached)',
    );
  }

  bool _isNetworkFailure(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError ||
        (error.type == DioExceptionType.unknown && error.response == null);
  }

  bool _isCacheable(String path) {
    return !path.startsWith('/auth/') &&
        !path.startsWith('/health/') &&
        path != '/journal-changes' &&
        path != '/me/export';
  }

  Future<Object?> _readCache(String path, Map<String, dynamic>? query) async {
    final cache = _cache;
    if (cache == null || !cache.available) {
      return null;
    }
    try {
      await cache.initialize();
      return await cache.getCachedResponse(_cacheKey(path, query));
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(
    String method,
    String path,
    Map<String, dynamic>? query,
    Object? data,
  ) async {
    final cache = _cache;
    if (cache == null ||
        !cache.available ||
        method != 'GET' ||
        !_isCacheable(path) ||
        (data is! Map && data is! List)) {
      return;
    }
    try {
      await cache.initialize();
      await cache.putCachedResponse(_cacheKey(path, query), data as Object);
    } catch (_) {
      // A cache failure must never fail a successful network request.
    }
  }

  String _cacheKey(String path, Map<String, dynamic>? query) {
    if (query == null || query.isEmpty) {
      return path;
    }
    final entries =
        query.entries
            .where((entry) => entry.value != null)
            .toList(growable: false)
          ..sort((a, b) => a.key.compareTo(b.key));
    if (entries.isEmpty) {
      return path;
    }
    final encoded = entries
        .map(
          (entry) =>
              '${Uri.encodeQueryComponent(entry.key)}='
              '${Uri.encodeQueryComponent('${entry.value}')}',
        )
        .join('&');
    return '$path?$encoded';
  }

  Future<bool> _refresh() {
    final existing = _refreshInFlight;
    if (existing != null) {
      return existing;
    }
    final future = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    _refreshInFlight = future;
    return future;
  }

  Future<bool> _performRefresh() async {
    final pair = await _tokens.read();
    if (pair == null || pair.refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await _refreshDio.post<dynamic>(
        '/auth/refresh',
        data: {'refresh_token': pair.refreshToken},
      );
      final body = response.data;
      final data = body is Map<String, dynamic> ? body['data'] : null;
      if (data is! Map<String, dynamic>) {
        return false;
      }
      final next = TokenPair.fromAuthData(data);
      if (next.accessToken.isEmpty || next.refreshToken.isEmpty) {
        return false;
      }
      await _tokens.write(next);
      return true;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        await _tokens.clear();
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  String get baseUrl => _baseUrl;
}
