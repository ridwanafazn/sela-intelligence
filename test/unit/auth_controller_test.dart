import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/auth/auth_controller.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/notifications/notification_service.dart';
import 'package:sela/core/notifications/notification_service_stub.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/core/offline/local_store_provider.dart';
import 'package:sela/core/providers.dart';

import '../helpers/fake_auth_repository.dart';

void main() {
  test('initialize without a token is unauthenticated', () async {
    final store = MemoryTokenStore();
    final repository = FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repository),
        localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
        notificationServiceProvider.overrideWithValue(
          StubNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).initialize();

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(repository.meCalls, 0);
  });

  test('initialize with a token restores the session', () async {
    final store = MemoryTokenStore();
    await store.write(
      TokenPair(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      ),
    );
    final repository = FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repository),
        localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
        notificationServiceProvider.overrideWithValue(
          StubNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).initialize();

    final state = container.read(authControllerProvider);
    expect(state.status, AuthStatus.authenticated);
    expect(state.me?.user.email, 'ridwan@example.com');
    expect(repository.meCalls, 1);
  });

  Future<(ProviderContainer, MemoryTokenStore)> startWith(
    ApiException error,
  ) async {
    final store = MemoryTokenStore();
    await store.write(
      TokenPair(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      ),
    );
    final repository = FakeAuthRepository()..meError = error;
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repository),
        localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
        notificationServiceProvider.overrideWithValue(
          StubNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.notifier).initialize();
    return (container, store);
  }

  test('a launch with no connection keeps the tokens', () async {
    final (container, store) = await startWith(
      const ApiException(code: 'CONNECTION_ERROR', message: 'offline'),
    );

    final state = container.read(authControllerProvider);
    expect(state.status, AuthStatus.unauthenticated);
    expect(state.error, contains('Tidak bisa terhubung'));
    expect(await store.read(), isNotNull);
  });

  test('a launch while the server answers 5xx keeps the tokens', () async {
    final (container, store) = await startWith(
      const ApiException(code: 'INTERNAL', message: 'down', statusCode: 503),
    );

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(await store.read(), isNotNull);
  });

  test('a launch the server refuses with 401 clears the tokens', () async {
    final (container, store) = await startWith(
      const ApiException(
        code: 'UNAUTHENTICATED',
        message: 'expired',
        statusCode: 401,
      ),
    );

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(await store.read(), isNull);
  });

  test('login authenticates and logout clears the token', () async {
    final store = MemoryTokenStore();
    final repository = FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repository),
        localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
        notificationServiceProvider.overrideWithValue(
          StubNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(authControllerProvider.notifier);
    await controller.login(email: 'ridwan@example.com', password: 'password');

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.authenticated,
    );

    await store.write(
      TokenPair(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      ),
    );
    await controller.logout();

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(repository.loggedOut, isTrue);
    expect(await store.read(), isNull);
  });

  test('delete account returns to unauthenticated state', () async {
    final store = MemoryTokenStore();
    final repository = FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repository),
        localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
        notificationServiceProvider.overrideWithValue(
          StubNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(authControllerProvider.notifier)
        .deleteAccount('password');

    expect(
      container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(repository.deleted, isTrue);
  });

  test('profile update and email verification refresh auth state', () async {
    final store = MemoryTokenStore();
    final repository = FakeAuthRepository(me: fakeMe(emailVerified: false));
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repository),
        localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
        notificationServiceProvider.overrideWithValue(
          StubNotificationService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(authControllerProvider.notifier);
    await controller.login(email: 'ridwan@example.com', password: 'password');

    await controller.updateProfile(
      displayName: 'Ridwan Baru',
      language: 'en',
      timezone: 'Asia/Makassar',
      communicationStyle: 'gentle',
    );

    var state = container.read(authControllerProvider);
    expect(state.me?.profile.displayName, 'Ridwan Baru');
    expect(state.me?.profile.language, 'en');
    expect(state.me?.profile.communicationStyle, 'gentle');
    expect(state.me?.user.emailVerified, isFalse);

    await controller.verifyEmail('token');
    state = container.read(authControllerProvider);
    expect(state.me?.user.emailVerified, isTrue);

    await controller.resendVerification();
    expect(repository.verificationRequested, isTrue);
  });
}
