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
      state = AuthState.authenticated(me);
    } on ApiException catch (error) {
      await ref.read(tokenStoreProvider).clear();
      state = AuthState.unauthenticated(error: error.userMessage);
    } catch (_) {
      await ref.read(tokenStoreProvider).clear();
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> login({required String email, required String password}) async {
    final me = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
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
  }) async {
    final me = await ref
        .read(authRepositoryProvider)
        .updateProfile(
          displayName: displayName,
          language: language,
          timezone: timezone,
          communicationStyle: communicationStyle,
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
  }

  void clearError() {
    if (state.error == null) {
      return;
    }
    state = AuthState(status: state.status, me: state.me);
  }
}
