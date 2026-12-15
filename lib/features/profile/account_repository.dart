import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'account_models.dart';

abstract class AccountRepository {
  Future<PrivacyPreferences> privacy();

  Future<PrivacyPreferences> updatePrivacy({
    String? aiContextMode,
    bool? memoryExtractionEnabled,
    bool? themeExtractionEnabled,
    bool? trackerContextEnabled,
    bool? profileContextEnabled,
  });

  Future<PrivacyPreferences> acceptConsents({
    required bool adultConfirmed,
    required String termsVersion,
    required String privacyVersion,
  });

  Future<Entitlement> entitlement();

  Future<String> exportData();
}

class HttpAccountRepository implements AccountRepository {
  HttpAccountRepository(this._api);

  final ApiClient _api;

  @override
  Future<PrivacyPreferences> privacy() async {
    final response = await _api.get('/me/privacy');
    return PrivacyPreferences.fromJson(dataMap(response));
  }

  @override
  Future<PrivacyPreferences> updatePrivacy({
    String? aiContextMode,
    bool? memoryExtractionEnabled,
    bool? themeExtractionEnabled,
    bool? trackerContextEnabled,
    bool? profileContextEnabled,
  }) async {
    final data = <String, dynamic>{};
    if (aiContextMode != null) {
      data['ai_context_mode'] = aiContextMode;
    }
    if (memoryExtractionEnabled != null) {
      data['memory_extraction_enabled'] = memoryExtractionEnabled;
    }
    if (themeExtractionEnabled != null) {
      data['theme_extraction_enabled'] = themeExtractionEnabled;
    }
    if (trackerContextEnabled != null) {
      data['tracker_context_enabled'] = trackerContextEnabled;
    }
    if (profileContextEnabled != null) {
      data['profile_context_enabled'] = profileContextEnabled;
    }
    final response = await _api.put('/me/privacy', data: data);
    return PrivacyPreferences.fromJson(dataMap(response));
  }

  @override
  Future<PrivacyPreferences> acceptConsents({
    required bool adultConfirmed,
    required String termsVersion,
    required String privacyVersion,
  }) async {
    await _api.put(
      '/me/consents',
      data: {
        'adult_confirmed': adultConfirmed,
        'terms_version': termsVersion,
        'privacy_version': privacyVersion,
      },
    );
    return privacy();
  }

  @override
  Future<Entitlement> entitlement() async {
    final response = await _api.get('/me/entitlements');
    return Entitlement.fromJson(dataMap(response));
  }

  @override
  Future<String> exportData() async {
    final response = await _api.get('/me/export');
    return const JsonEncoder.withIndent('  ').convert(response.data);
  }
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return HttpAccountRepository(ref.watch(apiClientProvider));
});

/// The plan on the profile card. Null when it cannot be read: the card is
/// optional, so a failure never breaks the rest of the profile. Dropped with
/// the screen, so the next person to sign in never sees the last one's plan.
final entitlementProvider = FutureProvider.autoDispose<Entitlement?>((
  ref,
) async {
  try {
    return await ref.read(accountRepositoryProvider).entitlement();
  } catch (_) {
    return null;
  }
});

/// The whole account as JSON, for the export button.
final exportDataProvider = Provider.autoDispose<Future<String> Function()>(
  (ref) =>
      () => ref.read(accountRepositoryProvider).exportData(),
);
