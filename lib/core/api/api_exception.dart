import 'dart:convert';

import 'package:dio/dio.dart';

class ApiErrorDetail {
  const ApiErrorDetail({
    required this.field,
    required this.code,
    required this.message,
  });

  final String field;
  final String code;
  final String message;

  factory ApiErrorDetail.fromJson(Map<String, dynamic> json) {
    return ApiErrorDetail(
      field: json['field'] as String? ?? '',
      code: json['code'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.requestId,
    this.retryAfter,
    this.details = const [],
  });

  final String code;
  final String message;
  final int? statusCode;
  final String? requestId;
  final Duration? retryAfter;
  final List<ApiErrorDetail> details;

  bool get isUnauthenticated => statusCode == 401;
  bool get isConflict => statusCode == 409;
  bool get isPreconditionRequired => statusCode == 428;
  bool get isRateLimited => statusCode == 429;

  String get userMessage {
    if (code == 'INVALID_CREDENTIALS') {
      return 'Email atau password salah.';
    }
    if (code == 'INVALID_PASSWORD') {
      return 'Password salah.';
    }
    if (isUnauthenticated) {
      return 'Sesi Anda berakhir. Silakan masuk lagi.';
    }
    if (isRateLimited) {
      return 'Terlalu banyak percobaan. Coba lagi sebentar.';
    }
    if (isPreconditionRequired) {
      return 'Muat ulang data terbaru sebelum menyimpan.';
    }
    if (statusCode != null && statusCode! >= 500) {
      return 'Server sedang bermasalah. Coba lagi.';
    }
    if (code == 'CONNECTION_ERROR' || code == 'TIMEOUT') {
      return 'Tidak bisa terhubung ke server. Periksa koneksi internet.';
    }
    return message.isEmpty ? 'Terjadi kesalahan.' : message;
  }

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    final status = response?.statusCode;
    final retryAfter = _parseRetryAfter(response?.headers);
    final body = _asMap(response?.data);
    final errorBody = _asMap(body?['error']);

    if (errorBody != null) {
      return ApiException(
        code: errorBody['code'] as String? ?? 'UNKNOWN',
        message: errorBody['message'] as String? ?? 'Terjadi kesalahan.',
        statusCode: status,
        requestId: errorBody['request_id'] as String?,
        retryAfter: retryAfter,
        details: _parseDetails(errorBody['details']),
      );
    }

    return ApiException(
      code: _networkCode(error.type),
      message: error.message ?? 'Terjadi kesalahan.',
      statusCode: status,
      retryAfter: retryAfter,
    );
  }

  @override
  String toString() => 'ApiException($code, status: $statusCode): $message';

  static String _networkCode(DioExceptionType type) {
    return switch (type) {
      DioExceptionType.connectionTimeout => 'TIMEOUT',
      DioExceptionType.sendTimeout => 'TIMEOUT',
      DioExceptionType.receiveTimeout => 'TIMEOUT',
      DioExceptionType.connectionError => 'CONNECTION_ERROR',
      DioExceptionType.badCertificate => 'CERTIFICATE_ERROR',
      DioExceptionType.cancel => 'CANCELLED',
      _ => 'NETWORK_ERROR',
    };
  }

  static Duration? _parseRetryAfter(Headers? headers) {
    final raw = headers?.value('retry-after');
    final seconds = int.tryParse(raw?.trim() ?? '');
    if (seconds == null || seconds < 0) {
      return null;
    }
    return Duration(seconds: seconds);
  }

  static List<ApiErrorDetail> _parseDetails(Object? raw) {
    if (raw is! List) {
      return const [];
    }
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ApiErrorDetail.fromJson)
        .toList(growable: false);
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
