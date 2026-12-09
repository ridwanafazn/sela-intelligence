import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/auth/auth_models.dart';
import '../../core/auth/auth_repository.dart';
import '../../core/providers.dart';

/// The devices signed in to this account. [working] is true while one is being
/// ended, so the buttons wait.
class SessionsState {
  const SessionsState({
    this.sessions = const [],
    this.error,
    this.working = false,
  });

  final List<AuthSession> sessions;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;
  final bool working;

  SessionsState copyWith({List<AuthSession>? sessions, bool? working}) {
    return SessionsState(
      sessions: sessions ?? this.sessions,
      error: error,
      working: working ?? this.working,
    );
  }
}

/// Dropped with the screen, so the next person to sign in on this phone never
/// sees the last person's devices.
final sessionsProvider =
    AsyncNotifierProvider.autoDispose<SessionsController, SessionsState>(
      SessionsController.new,
    );

class SessionsController extends AsyncNotifier<SessionsState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<SessionsState> build() async {
    try {
      return SessionsState(sessions: await _repo.listSessions());
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return SessionsState(error: error.userMessage);
    } catch (_) {
      return const SessionsState(error: 'Tidak bisa memuat sesi.');
    }
  }

  SessionsState get _current => state.requireValue;

  /// The retry after a failed read.
  void reload() => ref.invalidateSelf();

  /// Ends one session. Null when done; otherwise the message to show.
  Future<String?> revoke(AuthSession session) =>
      _act(() => _repo.revokeSession(session.id));

  /// Ends every session but this device's. Null when done; otherwise the
  /// message to show.
  Future<String?> revokeOthers() => _act(_repo.revokeOtherSessions);

  Future<String?> _act(Future<void> Function() action) async {
    if (!state.hasValue || _current.working) return null;
    state = AsyncData(_current.copyWith(working: true));
    try {
      await action();
      if (!ref.mounted) return null;
      final sessions = await _repo.listSessions();
      if (ref.mounted) {
        state = AsyncData(
          _current.copyWith(sessions: sessions, working: false),
        );
      }
      return null;
    } on ApiException catch (error) {
      if (ref.mounted) state = AsyncData(_current.copyWith(working: false));
      return error.userMessage;
    }
  }
}
