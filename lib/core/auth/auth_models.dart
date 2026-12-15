class User {
  const User({
    required this.id,
    required this.email,
    required this.emailVerified,
    required this.emailVerifiedAt,
    required this.createdAt,
  });

  final String id;
  final String email;
  final bool emailVerified;
  final DateTime? emailVerifiedAt;
  final DateTime createdAt;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      emailVerified: json['email_verified'] as bool? ?? false,
      emailVerifiedAt: DateTime.tryParse(
        json['email_verified_at'] as String? ?? '',
      ),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class Profile {
  const Profile({
    required this.displayName,
    required this.language,
    required this.timezone,
    required this.communicationStyle,
    this.gender,
    this.birthDate,
    this.city,
  });

  final String? displayName;
  final String language;
  final String timezone;
  final String communicationStyle;

  /// Optional things the person told about themselves. [gender] is `female` or
  /// `male`, [birthDate] is `yyyy-MM-dd`.
  final String? gender;
  final String? birthDate;
  final String? city;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      displayName: json['display_name'] as String?,
      language: json['language'] as String? ?? 'id',
      timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
      communicationStyle: json['communication_style'] as String? ?? 'adaptive',
      gender: json['gender'] as String?,
      birthDate: json['birth_date'] as String?,
      city: json['city'] as String?,
    );
  }
}

/// The optional facts as the edit screen sends them; null clears one.
class AboutYou {
  const AboutYou({this.gender, this.birthDate, this.city});

  final String? gender;
  final String? birthDate;
  final String? city;

  Map<String, dynamic> toJson() => {
    'gender': gender,
    'birth_date': birthDate,
    'city': city,
  };
}

class Me {
  const Me({required this.user, required this.profile});

  final User user;
  final Profile profile;

  factory Me.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    final profileJson = json['profile'];
    if (userJson is! Map<String, dynamic> ||
        profileJson is! Map<String, dynamic>) {
      throw const FormatException('Invalid /me payload');
    }
    return Me(
      user: User.fromJson(userJson),
      profile: Profile.fromJson(profileJson),
    );
  }
}

class AuthSession {
  const AuthSession({
    required this.id,
    required this.createdAt,
    required this.lastUsedAt,
    required this.expiresAt,
    required this.revokedAt,
    required this.current,
  });

  final String id;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  final DateTime expiresAt;
  final DateTime? revokedAt;
  final bool current;

  bool get active => revokedAt == null && expiresAt.isAfter(DateTime.now());

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      id: json['id'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      lastUsedAt: DateTime.tryParse(json['last_used_at'] as String? ?? ''),
      expiresAt:
          DateTime.tryParse(json['expires_at'] as String? ?? '') ??
          DateTime.now(),
      revokedAt: DateTime.tryParse(json['revoked_at'] as String? ?? ''),
      current: json['current'] as bool? ?? false,
    );
  }
}

class TokenPair {
  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  factory TokenPair.fromAuthData(Map<String, dynamic> data) {
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 900;
    return TokenPair(
      accessToken: data['access_token'] as String? ?? '',
      refreshToken: data['refresh_token'] as String? ?? '',
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
    );
  }

  factory TokenPair.fromStorageJson(Map<String, dynamic> json) {
    return TokenPair(
      accessToken: json['access_token'] as String? ?? '',
      refreshToken: json['refresh_token'] as String? ?? '',
      expiresAt:
          DateTime.tryParse(json['expires_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'expires_at': expiresAt.toUtc().toIso8601String(),
    };
  }
}
