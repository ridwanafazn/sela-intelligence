import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/insights/insight_repository.dart';
import 'package:sela/features/insights/insights_screen.dart';
import 'package:sela/features/privacy/privacy_screen.dart';
import 'package:sela/features/profile/account_models.dart';
import 'package:sela/features/profile/account_repository.dart';

class FakeAccountRepository implements AccountRepository {
  int acceptCalls = 0;
  PrivacyPreferences preferences = PrivacyPreferences(
    aiContextMode: 'journals_and_memories',
    memoryExtractionEnabled: true,
    sensitiveMemoryGranted: false,
    adultConfirmed: false,
    termsVersion: null,
    privacyVersion: null,
    updatedAt: DateTime.utc(2026, 11, 21),
  );

  @override
  Future<PrivacyPreferences> privacy() async => preferences;

  @override
  Future<PrivacyPreferences> updatePrivacy({
    String? aiContextMode,
    bool? memoryExtractionEnabled,
    bool? themeExtractionEnabled,
    bool? trackerContextEnabled,
    bool? profileContextEnabled,
  }) async {
    preferences = PrivacyPreferences(
      themeExtractionEnabled:
          themeExtractionEnabled ?? preferences.themeExtractionEnabled,
      trackerContextEnabled:
          trackerContextEnabled ?? preferences.trackerContextEnabled,
      aiContextMode: aiContextMode ?? preferences.aiContextMode,
      memoryExtractionEnabled:
          memoryExtractionEnabled ?? preferences.memoryExtractionEnabled,
      sensitiveMemoryGranted: preferences.sensitiveMemoryGranted,
      adultConfirmed: preferences.adultConfirmed,
      termsVersion: preferences.termsVersion,
      privacyVersion: preferences.privacyVersion,
      updatedAt: DateTime.utc(2026, 11, 21),
    );
    return preferences;
  }

  @override
  Future<PrivacyPreferences> acceptConsents({
    required bool adultConfirmed,
    required String termsVersion,
    required String privacyVersion,
  }) async {
    acceptCalls++;
    preferences = PrivacyPreferences(
      aiContextMode: preferences.aiContextMode,
      memoryExtractionEnabled: preferences.memoryExtractionEnabled,
      sensitiveMemoryGranted: preferences.sensitiveMemoryGranted,
      adultConfirmed: adultConfirmed,
      termsVersion: termsVersion,
      privacyVersion: privacyVersion,
      updatedAt: DateTime.utc(2026, 11, 21),
    );
    return preferences;
  }

  @override
  Future<Entitlement> entitlement() async {
    return Entitlement(
      plan: 'free',
      status: 'active',
      currentPeriodEnd: null,
      updatedAt: DateTime.utc(2026, 11, 21),
    );
  }

  @override
  Future<String> exportData() async => '{}';
}

class FakeInsightRepository implements InsightRepository {
  @override
  Future<InsightPage> list({
    String period = 'all',
    String? cursor,
    int limit = 20,
  }) async {
    return const InsightPage(items: [], nextCursor: null, hasMore: false);
  }

  @override
  Future<InsightAccepted> request({
    required String period,
    String? startDate,
    String? endDate,
    String? focus,
    String? idempotencyKey,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<InsightJob> job(String jobId) {
    throw UnimplementedError();
  }

  @override
  Future<InsightDetail> get(String id) {
    throw UnimplementedError();
  }

  @override
  Future<InsightDetail> feedback({
    required String id,
    required String action,
    String? note,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> delete(String id) {
    throw UnimplementedError();
  }

  @override
  Future<InsightSchedule> schedule() {
    throw UnimplementedError();
  }

  @override
  Future<InsightSchedule> updateSchedule({
    required bool enabled,
    String? cadence,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  testWidgets('privacy center accepts adult and legal consent', (tester) async {
    final repository = FakeAccountRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const PrivacyCenterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi legal'), findsOneWidget);
    await tester.tap(find.text('Tinjau dan setujui'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('17 tahun atau lebih'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();

    expect(repository.acceptCalls, 1);
    expect(repository.preferences.adultConfirmed, isTrue);
    expect(find.text('Konfirmasi legal'), findsNothing);
  });

  testWidgets('insights screen finishes loading into the empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          insightRepositoryProvider.overrideWithValue(FakeInsightRepository()),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const InsightsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada insight'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
