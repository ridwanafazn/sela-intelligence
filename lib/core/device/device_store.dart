import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Settings that belong to this phone, not to the account on the server.
abstract class DeviceStore {
  static const lockKey = 'sela.device.lock';
  static const lockFailsKey = 'sela.device.lock_fails';
  static const reminderKey = 'sela.device.daily_reminder';
  static const themeAskKey = 'sela.device.theme_ask_dismissed';
  static const startWithPasteKey = 'sela.device.start_with_paste';
  static const trackerPendingKey = 'sela.device.tracker_pending';

  /// Id of the account whose entries are in the local store. A session that
  /// ends with unsent work keeps the store; this says who it belongs to.
  static const dataOwnerKey = 'sela.device.data_owner';

  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureDeviceStore implements DeviceStore {
  SecureDeviceStore({FlutterSecureStorage? storage})
    : _storage = storage ?? FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  // An unreadable keystore also hides the session tokens, so treating it as
  // "nothing set" never exposes a signed-in journal.
  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Signing out must not fail because a setting could not be removed.
    }
  }
}

class MemoryDeviceStore implements DeviceStore {
  MemoryDeviceStore([Map<String, String>? values]) : values = {...?values};

  final Map<String, String> values;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

final deviceStoreProvider = Provider<DeviceStore>((ref) => SecureDeviceStore());
