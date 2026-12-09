import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/auth_repository.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/auth/sessions_controller.dart';

AuthSession _session(String id, {bool current = false}) => AuthSession(
  id: id,
  createdAt: DateTime.utc(2026, 12, 1),
  lastUsedAt: null,
  expiresAt: DateTime.utc(2027, 12, 1),
  revokedAt: null,
  current: current,
);

class _Repo implements AuthRepository {
  var sessions = [
    _session('here', current: true),
    _session('a'),
    _session('b'),
  ];
  Object? readError;
  Object? actionError;
  var reads = 0;
  final revoked = <String>[];
  var revokedOthers = 0;

  @override
  Future<List<AuthSession>> listSessions() async {
    reads++;
    final error = readError;
    if (error is ApiException) throw error;
    return List.of(sessions);
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    final error = actionError;
    if (error is ApiException) throw error;
    revoked.add(sessionId);
    sessions = [
      for (final s in sessions)
        if (s.id != sessionId) s,
    ];
  }

  @override
  Future<void> revokeOtherSessions() async {
    final error = actionError;
    if (error is ApiException) throw error;
    revokedOthers++;
    sessions = [
      for (final s in sessions)
        if (s.current) s,
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProviderContainer _container(_Repo repo) {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(sessionsProvider, (_, _) {});
  return container;
}

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

void main() {
  test('lists the devices signed in', () async {
    final container = _container(_Repo());

    final state = await container.read(sessionsProvider.future);

    expect(state.sessions.map((s) => s.id), ['here', 'a', 'b']);
    expect(state.error, isNull);
  });

  test('a failed read is a message, and a retry reads again', () async {
    final repo = _Repo()..readError = _offline;
    final container = _container(repo);

    final first = await container.read(sessionsProvider.future);
    expect(first.error, contains('Tidak bisa terhubung'));

    repo.readError = null;
    container.read(sessionsProvider.notifier).reload();
    final second = await container.read(sessionsProvider.future);

    expect(second.error, isNull);
    expect(second.sessions, hasLength(3));
  });

  test('ending one session reads the list again', () async {
    final repo = _Repo();
    final container = _container(repo);
    await container.read(sessionsProvider.future);

    final message = await container
        .read(sessionsProvider.notifier)
        .revoke(repo.sessions[1]);

    expect(message, isNull);
    expect(repo.revoked, ['a']);
    final state = container.read(sessionsProvider).requireValue;
    expect(state.sessions.map((s) => s.id), ['here', 'b']);
    expect(state.working, isFalse);
  });

  test('ending the others keeps this device', () async {
    final repo = _Repo();
    final container = _container(repo);
    await container.read(sessionsProvider.future);

    final message = await container
        .read(sessionsProvider.notifier)
        .revokeOthers();

    expect(message, isNull);
    expect(repo.revokedOthers, 1);
    expect(
      container.read(sessionsProvider).requireValue.sessions.map((s) => s.id),
      ['here'],
    );
  });

  test('a refused action says why and keeps the list', () async {
    final repo = _Repo();
    final container = _container(repo);
    await container.read(sessionsProvider.future);
    repo.actionError = _offline;

    final message = await container
        .read(sessionsProvider.notifier)
        .revoke(repo.sessions[1]);

    expect(message, contains('Tidak bisa terhubung'));
    final state = container.read(sessionsProvider).requireValue;
    expect(state.sessions, hasLength(3));
    expect(state.working, isFalse);
  });
}
