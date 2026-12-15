import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/core/offline/local_store_provider.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/auth/register_screen.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/insights/insight_repository.dart';
import 'package:sela/features/insights/insights_screen.dart';
import 'package:sela/features/privacy/consent.dart';
import 'package:sela/features/privacy/consent_card.dart';
import 'package:sela/features/profile/account_models.dart';
import 'package:sela/features/profile/account_repository.dart';

import '../helpers/fake_auth_repository.dart';

PrivacyPreferences _prefs({
  required bool adult,
  String? terms,
  String? privacy,
}) => PrivacyPreferences(
  aiContextMode: 'journals_and_memories',
  memoryExtractionEnabled: true,
  sensitiveMemoryGranted: false,
  adultConfirmed: adult,
  termsVersion: terms,
  privacyVersion: privacy,
  updatedAt: DateTime.utc(2026, 12, 9),
);

class _Account implements AccountRepository {
  _Account(this.preferences);

  PrivacyPreferences preferences;
  final accepted = <(bool, String, String)>[];

  @override
  Future<PrivacyPreferences> privacy() async => preferences;

  @override
  Future<PrivacyPreferences> acceptConsents({
    required bool adultConfirmed,
    required String termsVersion,
    required String privacyVersion,
  }) async {
    accepted.add((adultConfirmed, termsVersion, privacyVersion));
    preferences = _prefs(
      adult: adultConfirmed,
      terms: termsVersion,
      privacy: privacyVersion,
    );
    return preferences;
  }

  @override
  Future<PrivacyPreferences> updatePrivacy({
    String? aiContextMode,
    bool? memoryExtractionEnabled,
    bool? themeExtractionEnabled,
    bool? trackerContextEnabled,
    bool? profileContextEnabled,
  }) => throw UnimplementedError();

  @override
  Future<Entitlement> entitlement() => throw UnimplementedError();

  @override
  Future<String> exportData() async => '{}';
}

void main() {
  test('consent counts only for an adult on the current versions', () {
    expect(
      consentCurrent(
        _prefs(adult: true, terms: termsVersion, privacy: privacyVersion),
      ),
      isTrue,
    );
    expect(consentCurrent(_prefs(adult: false)), isFalse);
    expect(
      consentCurrent(
        _prefs(adult: true, terms: '2020-01-01', privacy: privacyVersion),
      ),
      isFalse,
    );
    expect(
      consentCurrent(_prefs(adult: true, terms: termsVersion, privacy: null)),
      isFalse,
    );
    expect(minimumAge, 17);
  });

  test('a refused AI call says what to do, not that something broke', () {
    const error = ApiException(
      code: 'CONSENT_REQUIRED',
      message: 'Confirm your age.',
      statusCode: 403,
    );
    expect(error.isConsentRequired, isTrue);
    expect(error.userMessage, contains('Profil > Privasi'));
    expect(error.isUnauthenticated, isFalse);
  });

  testWidgets('the home card asks an account that never agreed, once', (
    tester,
  ) async {
    final account = _Account(_prefs(adult: false));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountRepositoryProvider.overrideWithValue(account)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ConsentCard()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Setujui dulu untuk memakai fitur AI'), findsOneWidget);
    await tester.tap(find.text('Lihat dan setujui'));
    await tester.pumpAndSettle();

    // Not agreeing is refused before anything is sent.
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(account.accepted, isEmpty);
    expect(find.textContaining('Centang kotak'), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();

    expect(account.accepted, [(true, termsVersion, privacyVersion)]);
    expect(find.text('Setujui dulu untuk memakai fitur AI'), findsNothing);
  });

  testWidgets('the card stays away from an account that agreed', (
    tester,
  ) async {
    final account = _Account(
      _prefs(adult: true, terms: termsVersion, privacy: privacyVersion),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountRepositoryProvider.overrideWithValue(account)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ConsentCard()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Setujui dulu untuk memakai fitur AI'), findsNothing);
  });

  group('register', () {
    Future<_Account> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final account = _Account(_prefs(adult: false));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountRepositoryProvider.overrideWithValue(account),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
            deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
            localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return account;
    }

    Future<void> fill(WidgetTester tester) async {
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), 'ridwan@example.com');
      await tester.enterText(fields.at(2), 'password-aman');
      await tester.enterText(fields.at(3), 'password-aman');
    }

    testWidgets('needs the age and terms box ticked first', (tester) async {
      final account = await open(tester);
      await fill(tester);

      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Centang kotak usia'), findsOneWidget);
      expect(account.accepted, isEmpty);
    });

    testWidgets('saves the consent right after signing up', (tester) async {
      final account = await open(tester);
      await fill(tester);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();

      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(account.accepted, [(true, termsVersion, privacyVersion)]);
    });
  });

  testWidgets('a refused insight request opens the consent dialog', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final account = _Account(_prefs(adult: false));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountRepositoryProvider.overrideWithValue(account),
          insightRepositoryProvider.overrideWithValue(_RefusingInsights()),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const InsightsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buat insight'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mingguan').last);
    await tester.pumpAndSettle();

    expect(find.text('Sebelum memakai fitur AI'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();

    expect(account.accepted, [(true, termsVersion, privacyVersion)]);
    expect(find.text('Tersimpan. Minta insight lagi.'), findsOneWidget);
  });
}

class _RefusingInsights implements InsightRepository {
  @override
  Future<InsightPage> list({
    String period = 'all',
    String? cursor,
    int limit = 20,
  }) async => const InsightPage(items: [], nextCursor: null, hasMore: false);

  @override
  Future<InsightAccepted> request({
    required String period,
    String? startDate,
    String? endDate,
    String? focus,
    String? idempotencyKey,
  }) async => throw const ApiException(
    code: 'CONSENT_REQUIRED',
    message: 'Confirm your age.',
    statusCode: 403,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
