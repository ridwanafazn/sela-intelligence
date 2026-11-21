// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/auth_models.dart';
import '../auth/token_store.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({
    required Dio dio,
    required TokenStore tokens,
    required String baseUrl,
  }) : _dio = dio,
       _tokens = tokens,
       _baseUrl = baseUrl,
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
  }) {
    return _send('POST', path, data: data, headers: headers);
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
  }) async {
    final pair = await _tokens.read();
    final mergedHeaders = <String, String>{
      ...?headers,
      if (pair != null && pair.accessToken.isNotEmpty)
        'Authorization': 'Bearer ${pair.accessToken}',
    };

    try {
      return await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method, headers: mergedHeaders),
      );
    } on DioException catch (error) {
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
            return await _dio.request<dynamic>(
              path,
              data: data,
              queryParameters: query,
              options: Options(method: method, headers: retryHeaders),
            );
          } on DioException catch (retryError) {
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
