import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/auth/auth_controller.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/notifications/notification_service.dart';
import 'package:sela/core/notifications/notification_service_stub.dart';
import 'package:sela/core/offline/local_journal_store.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/core/offline/local_store_provider.dart';
import 'package:sela/core/providers.dart';

import '../helpers/fake_auth_repository.dart';

OutboxRecord _unsent(String id) => OutboxRecord(
  localId: id,
  operation: OutboxOperation.create,
  remoteId: null,
  baseVersion: 0,
  title: 'ditulis offline',
  content: 'belum terkirim',
  entryDate: '2026-12-09',
  status: 'pending',
  idempotencyKey: 'key-$id',
  createdAt: DateTime.utc(2026, 12, 9),
  attempts: 0,
  lastError: null,
);

class _Rig {
  _Rig() {
    container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(tokens),
        authRepositoryProvider.overrideWithValue(repo),
        localJournalStoreProvider.overrideWithValue(store),
        deviceStoreProvider.overrideWithValue(device),
        notificationServiceProvider.overrideWithValue(
          StubNotificationService(),
        ),
      ],
    );
  }

  final repo = FakeAuthRepository();
  final tokens = MemoryTokenStore();
  final store = MemoryJournalStore();
  final device = MemoryDeviceStore();
  late final ProviderContainer container;

  AuthController get auth => container.read(authControllerProvider.notifier);
  AuthState get state => container.read(authControllerProvider);

  Future<void> signIn() async {
    await auth.login(email: 'ridwan@example.com', password: 'password');
    await tokens.write(
      TokenPair(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      ),
    );
  }
}

void main() {
  late _Rig rig;

  setUp(() => rig = _Rig());
  tearDown(() => rig.container.dispose());

  test('expiry with an unsent entry keeps the store and says so', () async {
    await rig.signIn();
    await rig.store.enqueue(_unsent('a'));

    await rig.auth.expireSession();

    expect(rig.state.status, AuthStatus.unauthenticated);
    expect(rig.state.error, contains('aman di HP ini'));
    expect(await rig.tokens.read(), isNull);
    expect((await rig.store.outbox()).length, 1);
    expect(rig.repo.loggedOut, isFalse);
  });

  test('expiry with an unsent tracker event keeps the device keys', () async {
    await rig.signIn();
    await rig.device.write(DeviceStore.trackerPendingKey, '[{"id":"x"}]');
    await rig.device.write(DeviceStore.lockKey, 'pin');

    await rig.auth.expireSession();

    expect(rig.state.error, contains('aman di HP ini'));
    expect(await rig.device.read(DeviceStore.trackerPendingKey), isNotNull);
    expect(await rig.device.read(DeviceStore.lockKey), 'pin');
  });

  test('expiry with nothing unsent wipes like a sign-out', () async {
    await rig.signIn();
    await rig.device.write(DeviceStore.lockKey, 'pin');

    await rig.auth.expireSession();

    expect(rig.state.status, AuthStatus.unauthenticated);
    expect(rig.state.error, contains('masuk lagi'));
    expect(await rig.device.read(DeviceStore.lockKey), isNull);
    expect(await rig.device.read(DeviceStore.dataOwnerKey), isNull);
  });

  test('two screens expiring at once is harmless', () async {
    await rig.signIn();
    await rig.store.enqueue(_unsent('a'));

    await Future.wait([
      rig.auth.expireSession(),
      rig.auth.expireSession(),
      rig.auth.expireSession(),
    ]);

    expect(rig.state.status, AuthStatus.unauthenticated);
    expect((await rig.store.outbox()).length, 1);
  });

  test('expiry while already signed out does nothing', () async {
    await rig.auth.initialize();
    await rig.store.enqueue(_unsent('a'));

    await rig.auth.expireSession();

    expect(rig.state.status, AuthStatus.unauthenticated);
    expect((await rig.store.outbox()).length, 1);
  });

  test('the same account signing back in keeps what was unsent', () async {
    await rig.signIn();
    await rig.store.enqueue(_unsent('a'));
    await rig.auth.expireSession();

    await rig.auth.login(email: 'ridwan@example.com', password: 'password');

    expect(rig.state.status, AuthStatus.authenticated);
    expect((await rig.store.outbox()).length, 1);
  });

  test('another account signing in does not inherit or send it', () async {
    await rig.signIn();
    await rig.store.enqueue(_unsent('a'));
    await rig.device.write(DeviceStore.lockKey, 'pin');
    await rig.auth.expireSession();

    rig.repo.currentUser = Me(
      user: User(
        id: 'user-2',
        email: 'lain@example.com',
        emailVerified: true,
        emailVerifiedAt: DateTime.utc(2026, 11, 16),
        createdAt: DateTime.utc(2026, 11, 16),
      ),
      profile: fakeMe().profile,
    );
    await rig.auth.login(email: 'lain@example.com', password: 'password');

    expect(rig.state.status, AuthStatus.authenticated);
    expect(await rig.store.outbox(), isEmpty);
    expect(await rig.device.read(DeviceStore.lockKey), isNull);
    expect(await rig.device.read(DeviceStore.dataOwnerKey), 'user-2');
  });

  test('a phone with no owner on record keeps its data on sign-in', () async {
    await rig.store.enqueue(_unsent('a'));

    await rig.auth.login(email: 'ridwan@example.com', password: 'password');

    expect((await rig.store.outbox()).length, 1);
    expect(await rig.device.read(DeviceStore.dataOwnerKey), 'user-1');
  });

  test('an explicit sign-out still wipes everything', () async {
    await rig.signIn();
    await rig.store.enqueue(_unsent('a'));

    await rig.auth.logout();

    expect(await rig.store.outbox(), isEmpty);
    expect(await rig.device.read(DeviceStore.dataOwnerKey), isNull);
  });
}
