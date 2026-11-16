import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_models.dart';

abstract class TokenStore {
  Future<TokenPair?> read();
  Future<void> write(TokenPair tokens);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? FlutterSecureStorage();

  static const String _key = 'sela.auth.tokens';
  final FlutterSecureStorage _storage;

  @override
  Future<TokenPair?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        await clear();
        return null;
      }
      return TokenPair.fromStorageJson(decoded);
    } catch (_) {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(TokenPair tokens) {
    return _storage.write(key: _key, value: jsonEncode(tokens.toStorageJson()));
  }

  @override
  Future<void> clear() {
    return _storage.delete(key: _key);
  }
}

class MemoryTokenStore implements TokenStore {
  TokenPair? _value;

  @override
  Future<TokenPair?> read() async => _value;

  @override
  Future<void> write(TokenPair tokens) async {
    _value = tokens;
  }

  @override
  Future<void> clear() async {
    _value = null;
  }
}
