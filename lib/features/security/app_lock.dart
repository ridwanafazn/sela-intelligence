import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/device/device_store.dart';

const pinLength = 4;

/// Leaving the app briefly (a file sheet, a copied code) does not lock it.
const lockGrace = Duration(seconds: 30);

const _freeTries = 5;
const _cooldown = Duration(seconds: 30);

class AppLockState {
  const AppLockState({
    this.ready = false,
    this.enabled = false,
    this.locked = false,
    this.waitUntil,
  });

  final bool ready;
  final bool enabled;
  final bool locked;

  /// Set after too many wrong PINs.
  final DateTime? waitUntil;
}

class AppLockController extends Notifier<AppLockState> {
  String? _secret; // "salt:hash"
  int _fails = 0;
  DateTime? _leftAt;

  DeviceStore get _store => ref.read(deviceStoreProvider);

  @override
  AppLockState build() {
    _load();
    return const AppLockState();
  }

  Future<void> _load() async {
    final secret = await _store.read(DeviceStore.lockKey);
    final fails = await _store.read(DeviceStore.lockFailsKey);
    if (!ref.mounted) return;
    _secret = secret;
    _fails = int.tryParse(fails ?? '') ?? 0;
    final on = secret != null;
    state = AppLockState(
      ready: true,
      enabled: on,
      locked: on,
      // Restarting the app does not reset the cooldown.
      waitUntil: _fails >= _freeTries ? DateTime.now().add(_cooldown) : null,
    );
  }

  String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  bool _matches(String pin) {
    final parts = _secret?.split(':');
    return parts != null &&
        parts.length == 2 &&
        _hash(parts[0], pin) == parts[1];
  }

  Future<void> setPin(String pin) async {
    final random = Random.secure();
    final salt = base64Url.encode(
      List.generate(16, (_) => random.nextInt(256)),
    );
    final secret = '$salt:${_hash(salt, pin)}';
    await _store.write(DeviceStore.lockKey, secret);
    await _store.delete(DeviceStore.lockFailsKey);
    _secret = secret;
    _fails = 0;
    state = const AppLockState(ready: true, enabled: true);
  }

  /// False when the PIN is wrong or the cooldown is still running.
  Future<bool> unlock(String pin, {DateTime? now}) async {
    final time = now ?? DateTime.now();
    final wait = state.waitUntil;
    if (wait != null && time.isBefore(wait)) return false;
    if (_matches(pin)) {
      _fails = 0;
      await _store.delete(DeviceStore.lockFailsKey);
      state = const AppLockState(ready: true, enabled: true);
      return true;
    }
    _fails++;
    await _store.write(DeviceStore.lockFailsKey, '$_fails');
    state = AppLockState(
      ready: true,
      enabled: true,
      locked: state.locked,
      waitUntil: _fails >= _freeTries ? time.add(_cooldown) : null,
    );
    return false;
  }

  Future<bool> disable(String pin) async {
    if (!await unlock(pin)) return false;
    await _store.delete(DeviceStore.lockKey);
    _secret = null;
    state = const AppLockState(ready: true);
    return true;
  }

  void leftApp({DateTime? now}) => _leftAt ??= now ?? DateTime.now();

  void returned({DateTime? now}) {
    final left = _leftAt;
    _leftAt = null;
    if (left == null || !state.enabled) return;
    if ((now ?? DateTime.now()).difference(left) < lockGrace) return;
    state = AppLockState(
      ready: true,
      enabled: true,
      locked: true,
      waitUntil: state.waitUntil,
    );
  }
}

final appLockProvider = NotifierProvider<AppLockController, AppLockState>(
  AppLockController.new,
);
