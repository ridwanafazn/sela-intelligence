import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/auth_repository.dart';

Me fakeMe({String? displayName = 'Ridwan'}) {
  return Me(
    user: User(
      id: 'user-1',
      email: 'ridwan@example.com',
      createdAt: DateTime.utc(2026, 11, 16),
    ),
    profile: Profile(
      displayName: displayName,
      language: 'id',
      timezone: 'Asia/Jakarta',
      communicationStyle: 'supportive',
    ),
  );
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({Me? me}) : _me = me ?? fakeMe();

  Me _me;
  int meCalls = 0;
  bool loggedOut = false;
  bool deleted = false;

  set currentUser(Me me) => _me = me;

  @override
  Future<Me> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _me = fakeMe(displayName: displayName);
    return _me;
  }

  @override
  Future<Me> login({required String email, required String password}) async {
    return _me;
  }

  @override
  Future<Me> me() async {
    meCalls++;
    return _me;
  }

  @override
  Future<void> logout() async {
    loggedOut = true;
  }

  @override
  Future<void> deleteAccount(String password) async {
    deleted = true;
  }
}
