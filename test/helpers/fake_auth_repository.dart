import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/auth_repository.dart';

Me fakeMe({
  String? displayName = 'Ridwan',
  bool emailVerified = true,
  String communicationStyle = 'adaptive',
}) {
  return Me(
    user: User(
      id: 'user-1',
      email: 'ridwan@example.com',
      emailVerified: emailVerified,
      emailVerifiedAt: emailVerified ? DateTime.utc(2026, 11, 16) : null,
      createdAt: DateTime.utc(2026, 11, 16),
    ),
    profile: Profile(
      displayName: displayName,
      language: 'id',
      timezone: 'Asia/Jakarta',
      communicationStyle: communicationStyle,
    ),
  );
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({Me? me}) : _me = me ?? fakeMe();

  Me _me;
  int meCalls = 0;

  /// When set, `me()` throws it instead of answering.
  ApiException? meError;
  bool loggedOut = false;
  bool deleted = false;
  bool verificationRequested = false;
  bool passwordResetRequested = false;
  bool passwordResetConfirmed = false;
  int revokedSessions = 0;
  int revokedOtherSessions = 0;

  set currentUser(Me me) => _me = me;

  @override
  Future<Me> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _me = fakeMe(displayName: displayName, emailVerified: false);
    return _me;
  }

  @override
  Future<Me> login({required String email, required String password}) async {
    return _me;
  }

  /// The optional facts sent with each profile update.
  final sentAbout = <AboutYou?>[];

  @override
  Future<Me> me() async {
    meCalls++;
    final error = meError;
    if (error != null) {
      throw error;
    }
    return _me;
  }

  @override
  Future<Me> updateProfile({
    required String displayName,
    required String language,
    required String timezone,
    required String communicationStyle,
    AboutYou? about,
  }) async {
    sentAbout.add(about);
    _me = Me(
      user: _me.user,
      profile: Profile(
        displayName: displayName.trim().isEmpty ? null : displayName.trim(),
        language: language,
        timezone: timezone,
        communicationStyle: communicationStyle,
        gender: about == null ? _me.profile.gender : about.gender,
        birthDate: about == null ? _me.profile.birthDate : about.birthDate,
        city: about == null ? _me.profile.city : about.city,
      ),
    );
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

  @override
  Future<void> requestEmailVerification() async {
    verificationRequested = true;
  }

  @override
  Future<void> confirmEmailVerification(String token) async {
    _me = Me(
      user: User(
        id: _me.user.id,
        email: _me.user.email,
        emailVerified: true,
        emailVerifiedAt: DateTime.now().toUtc(),
        createdAt: _me.user.createdAt,
      ),
      profile: _me.profile,
    );
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    passwordResetRequested = true;
  }

  @override
  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {
    passwordResetConfirmed = true;
  }

  @override
  Future<List<AuthSession>> listSessions() async {
    return [
      AuthSession(
        id: 'session-1',
        createdAt: DateTime.utc(2026, 11, 16),
        lastUsedAt: DateTime.utc(2026, 11, 16),
        expiresAt: DateTime.utc(2026, 12, 16),
        revokedAt: null,
        current: true,
      ),
    ];
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    revokedSessions++;
  }

  @override
  Future<void> revokeOtherSessions() async {
    revokedOtherSessions++;
  }
}
