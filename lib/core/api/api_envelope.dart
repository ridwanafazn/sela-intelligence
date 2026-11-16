import 'package:dio/dio.dart';

import 'api_exception.dart';

Map<String, dynamic> dataMap(Response<dynamic> response) {
  final body = response.data;
  if (body is Map<String, dynamic>) {
    final data = body['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
  }
  throw const ApiException(
    code: 'INVALID_RESPONSE',
    message: 'Respons server tidak dikenali.',
  );
}

List<dynamic> dataList(Response<dynamic> response) {
  final body = response.data;
  if (body is Map<String, dynamic>) {
    final data = body['data'];
    if (data is List) {
      return data;
    }
  }
  throw const ApiException(
    code: 'INVALID_RESPONSE',
    message: 'Respons server tidak dikenali.',
  );
}

Map<String, dynamic> paginationMap(Response<dynamic> response) {
  final body = response.data;
  if (body is Map<String, dynamic>) {
    final pagination = body['pagination'];
    if (pagination is Map<String, dynamic>) {
      return pagination;
    }
  }
  return const {};
}
