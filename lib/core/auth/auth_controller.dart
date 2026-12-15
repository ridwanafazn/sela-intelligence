import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../device/device_store.dart';
import '../api/api_exception.dart';
import '../notifications/notification_service.dart';
import '../offline/local_store_provider.dart';
import '../providers.dart';
import 'auth_models.dart';

enum AuthStatus { loading, unauthenticated, authenticated }

class AuthState {
  const AuthState({required this.status, this.me, this.error});

  const AuthState.loading()
    : status = AuthStatus.loading,
      me = null,
      error = null;

  const AuthState.unauthenticated({this.error})
    : status = AuthStatus.unauthenticated,
      me = null;

  const AuthState.authenticated(Me this.me)
    : status = AuthStatus.authenticated,
      error = null;

  final AuthStatus status;
  final Me? me;
  final String? error;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState.loading();

  Future<void> initialize() async {
    final tokens = await ref.read(tokenStoreProvider).read();
    if (tokens == null) {
      state = const AuthState.unauthenticated();
      return;
    }

    try {
      final me = await ref.read(authRepositoryProvider).me();
      await _markOwner(me);
      state = AuthState.authenticated(me);
    } on ApiException catch (error) {
      // Only the server saying the session is invalid ends it. No signal, a
      // timeout or a server that is down for a minute must not sign anyone
      // out: the tokens stay and the next launch tries again.
      if (error.isUnauthenticated) {
        await ref.read(tokenStoreProvider).clear();
      }
      state = AuthState.unauthenticated(error: error.userMessage);
    } catch (_) {
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> login({required String email, required String password}) async {
    final me = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    await _settleOwner(me);
    state = AuthState.authenticated(me);
  }

  Future<void> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final me = await ref
        .read(authRepositoryProvider)
        .register(email: email, password: password, displayName: displayName);
    await _settleOwner(me);
    state = AuthState.authenticated(me);
  }

  Future<void> refreshMe() async {
    final me = await ref.read(authRepositoryProvider).me();
    state = AuthState.authenticated(me);
  }

  Future<void> updateProfile({
    required String displayName,
    required String language,
    required String timezone,
    required String communicationStyle,
    AboutYou? about,
  }) async {
    final me = await ref
        .read(authRepositoryProvider)
        .updateProfile(
          displayName: displayName,
          language: language,
          timezone: timezone,
          communicationStyle: communicationStyle,
          about: about,
        );
    state = AuthState.authenticated(me);
  }

  Future<void> verifyEmail(String token) async {
    await ref.read(authRepositoryProvider).confirmEmailVerification(token);
    await refreshMe();
  }

  Future<void> confirmEmailToken(String token) async {
    await ref.read(authRepositoryProvider).confirmEmailVerification(token);
    if (state.status == AuthStatus.authenticated) {
      await refreshMe();
    }
  }

  Future<void> resendVerification() {
    return ref.read(authRepositoryProvider).requestEmailVerification();
  }

  /// Asks for a password reset mail. The screen shows an [ApiException].
  Future<void> requestPasswordReset(String email) {
    return ref.read(authRepositoryProvider).requestPasswordReset(email);
  }

  /// Sets the new password with the token from the mail.
  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) {
    return ref
        .read(authRepositoryProvider)
        .confirmPasswordReset(token: token, newPassword: newPassword);
  }

  /// The server refused the session (a 401 after a refresh). Signing out is
  /// right, but wiping the phone is not when entries or tracker events were
  /// never sent: they exist only here. With unsent work the store and the
  /// device settings stay, and signing in as the same account sends them.
  /// Safe to call from several screens at once.
  Future<void> expireSession() async {
    if (_expiring || state.status == AuthStatus.unauthenticated) {
      return;
    }
    _expiring = true;
    try {
      if (!await _hasUnsentWork()) {
        await logout();
        state = const AuthState.unauthenticated(error: _expiredMessage);
        return;
      }
      await ref.read(tokenStoreProvider).clear();
      state = const AuthState.unauthenticated(error: _expiredKeptMessage);
    } finally {
      _expiring = false;
    }
  }

  static const _expiredMessage = 'Sesimu berakhir. Silakan masuk lagi.';
  static const _expiredKeptMessage =
      'Sesimu berakhir. Yang belum terkirim tetap aman di HP ini dan '
      'terkirim setelah kamu masuk lagi.';

  bool _expiring = false;

  Future<bool> _hasUnsentWork() async {
    final store = ref.read(localJournalStoreProvider);
    if (store.available) {
      await store.initialize();
      if ((await store.outbox()).isNotEmpty) {
        return true;
      }
    }
    final pending = await ref
        .read(deviceStoreProvider)
        .read(DeviceStore.trackerPendingKey);
    return pending != null && pending.isNotEmpty;
  }

  /// Best effort: a keystore that cannot be written must not block signing in.
  Future<void> _markOwner(Me me) async {
    try {
      await ref
          .read(deviceStoreProvider)
          .write(DeviceStore.dataOwnerKey, me.user.id);
    } catch (_) {}
  }

  /// A different account signing in must not inherit, or send, what the
  /// previous one left on the phone. No owner on record (an install from before
  /// this was written) keeps today's behaviour: the data stays.
  Future<void> _settleOwner(Me me) async {
    final owner = await ref
        .read(deviceStoreProvider)
        .read(DeviceStore.dataOwnerKey);
    if (owner != null && owner != me.user.id) {
      await ref.read(notificationServiceProvider).cancelInsightReminder();
      await _forgetDeviceSettings();
      await ref.read(localJournalStoreProvider).clear();
    }
    await _markOwner(me);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    await ref.read(tokenStoreProvider).clear();
    await ref.read(notificationServiceProvider).cancelInsightReminder();
    await _forgetDeviceSettings();
    await ref.read(localJournalStoreProvider).clear();
    state = const AuthState.unauthenticated();
  }

  Future<void> deleteAccount(String password) async {
    await ref.read(authRepositoryProvider).deleteAccount(password);
    await ref.read(tokenStoreProvider).clear();
    await ref.read(notificationServiceProvider).cancelInsightReminder();
    await _forgetDeviceSettings();
    await ref.read(localJournalStoreProvider).clear();
    state = const AuthState.unauthenticated();
  }

  /// The lock and the daily reminder belong to whoever was signed in.
  Future<void> _forgetDeviceSettings() async {
    await ref.read(notificationServiceProvider).cancelDailyReminder();
    final device = ref.read(deviceStoreProvider);
    await device.delete(DeviceStore.lockKey);
    await device.delete(DeviceStore.lockFailsKey);
    await device.delete(DeviceStore.reminderKey);
    await device.delete(DeviceStore.themeAskKey);
    await device.delete(DeviceStore.trackerPendingKey);
    await device.delete(DeviceStore.dataOwnerKey);
  }

  void clearError() {
    if (state.error == null) {
      return;
    }
    state = AuthState(status: state.status, me: state.me);
  }
}
