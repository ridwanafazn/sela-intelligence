class PrivacyPreferences {
  const PrivacyPreferences({
    required this.aiContextMode,
    required this.memoryExtractionEnabled,
    required this.sensitiveMemoryGranted,
    required this.adultConfirmed,
    required this.termsVersion,
    required this.privacyVersion,
    required this.updatedAt,
    this.themeExtractionEnabled,
    this.trackerContextEnabled,
    this.profileContextEnabled,
  });

  final String aiContextMode;

  /// Null when the server does not have themes yet.
  final bool? themeExtractionEnabled;

  /// Whether the AI may read the habit trackers. Null when the server does not
  /// have trackers yet.
  final bool? trackerContextEnabled;
  final bool memoryExtractionEnabled;

  /// Whether SELA may answer with the person's age, gender and city in mind.
  /// Null when the server does not keep those yet.
  final bool? profileContextEnabled;
  final bool sensitiveMemoryGranted;
  final bool adultConfirmed;
  final String? termsVersion;
  final String? privacyVersion;
  final DateTime updatedAt;

  factory PrivacyPreferences.fromJson(Map<String, dynamic> json) {
    return PrivacyPreferences(
      themeExtractionEnabled: json['theme_extraction_enabled'] as bool?,
      trackerContextEnabled: json['tracker_context_enabled'] as bool?,
      profileContextEnabled: json['profile_context_enabled'] as bool?,
      aiContextMode:
          json['ai_context_mode'] as String? ?? 'journals_and_memories',
      memoryExtractionEnabled:
          json['memory_extraction_enabled'] as bool? ?? true,
      sensitiveMemoryGranted:
          json['sensitive_memory_granted'] as bool? ?? false,
      adultConfirmed: json['adult_confirmed'] as bool? ?? false,
      termsVersion: json['terms_version'] as String?,
      privacyVersion: json['privacy_version'] as String?,
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class Entitlement {
  const Entitlement({
    required this.plan,
    required this.status,
    required this.currentPeriodEnd,
    required this.updatedAt,
  });

  final String plan;
  final String status;
  final DateTime? currentPeriodEnd;
  final DateTime updatedAt;

  bool get isPremium => plan == 'premium';

  factory Entitlement.fromJson(Map<String, dynamic> json) {
    return Entitlement(
      plan: json['plan'] as String? ?? 'free',
      status: json['status'] as String? ?? 'active',
      currentPeriodEnd: DateTime.tryParse(
        json['current_period_end'] as String? ?? '',
      ),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
