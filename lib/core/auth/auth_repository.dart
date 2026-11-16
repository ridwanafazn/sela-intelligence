import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../api/api_envelope.dart';
import '../api/api_exception.dart';
import 'auth_models.dart';
import 'token_store.dart';

abstract class AuthRepository {
  Future<Me> register({
    required String email,
    required String password,
    String? displayName,
  });

  Future<Me> login({required String email, required String password});

  Future<Me> me();

  Future<void> logout();

  Future<void> deleteAccount(String password);
}

class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStore _tokens;

  @override
  Future<Me> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final response = await _api.post(
      '/auth/register',
      data: {
        'email': email,
        'password': password,
        if (displayName != null && displayName.trim().isNotEmpty)
          'display_name': displayName.trim(),
      },
    );
    await _storeTokens(response);
    return me();
  }

  @override
  Future<Me> login({required String email, required String password}) async {
    final response = await _api.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    await _storeTokens(response);
    return me();
  }

  @override
  Future<Me> me() async {
    final response = await _api.get('/me');
    return Me.fromJson(dataMap(response));
  }

  @override
  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } on ApiException {
      // Local logout must still succeed when the server session is gone.
    }
    await _tokens.clear();
  }

  @override
  Future<void> deleteAccount(String password) async {
    await _api.delete(
      '/me',
      data: {'password': password, 'confirmation': 'DELETE'},
    );
    await _tokens.clear();
  }

  Future<void> _storeTokens(Response<dynamic> response) async {
    final tokens = TokenPair.fromAuthData(dataMap(response));
    if (tokens.accessToken.isEmpty || tokens.refreshToken.isEmpty) {
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Server tidak mengembalikan token yang valid.',
      );
    }
    await _tokens.write(tokens);
  }
}
