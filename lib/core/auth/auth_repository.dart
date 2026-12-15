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

  Future<Me> updateProfile({
    required String displayName,
    required String language,
    required String timezone,
    required String communicationStyle,
    AboutYou? about,
  });

  Future<void> logout();

  Future<void> deleteAccount(String password);

  Future<void> requestEmailVerification();

  Future<void> confirmEmailVerification(String token);

  Future<void> requestPasswordReset(String email);

  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
  });

  Future<List<AuthSession>> listSessions();

  Future<void> revokeSession(String sessionId);

  Future<void> revokeOtherSessions();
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
  Future<Me> updateProfile({
    required String displayName,
    required String language,
    required String timezone,
    required String communicationStyle,
    AboutYou? about,
  }) async {
    final trimmed = displayName.trim();
    final response = await _api.patch(
      '/me',
      data: {
        'display_name': trimmed.isEmpty ? null : trimmed,
        'language': language,
        'timezone': timezone,
        'communication_style': communicationStyle,
        ...?about?.toJson(),
      },
    );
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

  @override
  Future<void> requestEmailVerification() async {
    await _api.post('/auth/email-verification/resend');
  }

  @override
  Future<void> confirmEmailVerification(String token) async {
    await _api.post(
      '/auth/email-verification/confirm',
      data: {'token': token.trim()},
    );
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _api.post(
      '/auth/password-reset/request',
      data: {'email': email.trim()},
    );
  }

  @override
  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {
    await _api.post(
      '/auth/password-reset/confirm',
      data: {'token': token.trim(), 'new_password': newPassword},
    );
  }

  @override
  Future<List<AuthSession>> listSessions() async {
    final response = await _api.get('/auth/sessions');
    return dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(AuthSession.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    await _api.delete('/auth/sessions/$sessionId');
  }

  @override
  Future<void> revokeOtherSessions() async {
    await _api.delete('/auth/sessions');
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
