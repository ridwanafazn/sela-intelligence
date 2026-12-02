import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/features/companion/companion_models.dart';
import 'package:sela/features/journal/journal_models.dart';

void main() {
  test('TokenPair parses auth data and storage JSON', () {
    final pair = TokenPair.fromAuthData({
      'access_token': 'access',
      'refresh_token': 'refresh',
      'expires_in': 900,
    });

    expect(pair.accessToken, 'access');
    expect(pair.refreshToken, 'refresh');
    expect(pair.expiresAt.isAfter(DateTime.now().toUtc()), isTrue);

    final restored = TokenPair.fromStorageJson(pair.toStorageJson());
    expect(restored.accessToken, pair.accessToken);
    expect(restored.refreshToken, pair.refreshToken);
  });

  test('MemoryTokenStore writes, reads, and clears', () async {
    final store = MemoryTokenStore();
    expect(await store.read(), isNull);

    await store.write(
      TokenPair(
        accessToken: 'a',
        refreshToken: 'r',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      ),
    );
    expect((await store.read())?.accessToken, 'a');

    await store.clear();
    expect(await store.read(), isNull);
  });

  test('JournalEntry derives title and excerpt', () {
    final entry = JournalEntry.fromJson({
      'id': 'j1',
      'title': null,
      'content': 'Baris pertama yang cukup panjang. ${'kata ' * 60}',
      'entry_date': '2026-11-16',
      'status': 'active',
      'version': 2,
      'created_at': '2026-11-16T10:00:00Z',
      'updated_at': '2026-11-16T10:00:00Z',
    });

    expect(entry.displayTitle, startsWith('Baris pertama yang cukup panjang.'));
    expect(entry.excerpt.endsWith('...'), isTrue);
    expect(entry.version, 2);
  });

  test('Companion payload parses', () {
    final result = SendResult.fromJson({
      'user_message': {
        'id': 'm1',
        'role': 'user',
        'content': 'Halo',
        'created_at': '2026-11-16T10:00:00Z',
      },
      'assistant_message': {
        'id': 'm2',
        'role': 'assistant',
        'content': 'Saya mendengar.',
        'created_at': '2026-11-16T10:00:01Z',
      },
    });

    expect(result.userMessage.isUser, isTrue);
    expect(result.assistantMessage.content, 'Saya mendengar.');
  });

  test('ApiException reads the canonical error envelope', () {
    final requestOptions = RequestOptions(path: '/journals');
    final response = Response<dynamic>(
      requestOptions: requestOptions,
      statusCode: 409,
      data: {
        'error': {
          'code': 'CONFLICT',
          'message': 'Journal version conflict.',
          'details': [
            {
              'field': 'If-Match',
              'code': 'STALE',
              'message': 'Version is stale.',
            },
          ],
          'request_id': 'req-1',
        },
      },
      headers: Headers.fromMap({
        'retry-after': ['3'],
      }),
    );

    final exception = ApiException.fromDio(
      DioException(
        requestOptions: requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
      ),
    );

    expect(exception.code, 'CONFLICT');
    expect(exception.isConflict, isTrue);
    expect(exception.requestId, 'req-1');
    expect(exception.retryAfter, const Duration(seconds: 3));
    expect(exception.details.single.field, 'If-Match');
  });

  test('ApiException maps login and re-auth errors before generic 401', () {
    const invalidCredentials = ApiException(
      code: 'INVALID_CREDENTIALS',
      message: 'Email or password is incorrect.',
      statusCode: 401,
    );
    expect(invalidCredentials.userMessage, 'Email atau password salah.');

    const invalidPassword = ApiException(
      code: 'INVALID_PASSWORD',
      message: 'The password is incorrect.',
      statusCode: 403,
    );
    expect(invalidPassword.userMessage, 'Password salah.');

    const expiredSession = ApiException(
      code: 'UNAUTHENTICATED',
      message: 'Authentication is required.',
      statusCode: 401,
    );
    expect(
      expiredSession.userMessage,
      'Sesi Anda berakhir. Silakan masuk lagi.',
    );
  });
}
