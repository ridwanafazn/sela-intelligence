import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/features/privacy/privacy_screen.dart';
import 'package:sela/features/profile/account_models.dart';
import 'package:sela/features/profile/account_repository.dart';

class _Account implements AccountRepository {
  _Account({bool? trackerContext})
    : preferences = PrivacyPreferences(
        aiContextMode: 'journals_and_memories',
        memoryExtractionEnabled: true,
        sensitiveMemoryGranted: false,
        adultConfirmed: true,
        termsVersion: '1',
        privacyVersion: '1',
        updatedAt: DateTime.utc(2026, 12, 9),
        trackerContextEnabled: trackerContext,
      );

  PrivacyPreferences preferences;
  final sent = <bool?>[];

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
    sent.add(trackerContextEnabled);
    preferences = PrivacyPreferences(
      aiContextMode: aiContextMode ?? preferences.aiContextMode,
      memoryExtractionEnabled:
          memoryExtractionEnabled ?? preferences.memoryExtractionEnabled,
      sensitiveMemoryGranted: preferences.sensitiveMemoryGranted,
      adultConfirmed: preferences.adultConfirmed,
      termsVersion: preferences.termsVersion,
      privacyVersion: preferences.privacyVersion,
      updatedAt: DateTime.utc(2026, 12, 9),
      trackerContextEnabled:
          trackerContextEnabled ?? preferences.trackerContextEnabled,
    );
    return preferences;
  }

  @override
  Future<PrivacyPreferences> acceptConsents({
    required bool adultConfirmed,
    required String termsVersion,
    required String privacyVersion,
  }) => throw UnimplementedError();

  @override
  Future<Entitlement> entitlement() => throw UnimplementedError();

  @override
  Future<String> exportData() async => '{}';
}

Future<void> _open(WidgetTester tester, _Account account) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [accountRepositoryProvider.overrideWithValue(account)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const PrivacyCenterScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('an old server without the field reads as unknown, not off', () {
    final old = PrivacyPreferences.fromJson({'ai_context_mode': 'journals'});
    expect(old.trackerContextEnabled, isNull);
    final current = PrivacyPreferences.fromJson({
      'tracker_context_enabled': false,
    });
    expect(current.trackerContextEnabled, isFalse);
  });

  testWidgets('the switch is hidden on a server without trackers', (
    tester,
  ) async {
    await _open(tester, _Account());
    expect(find.text('Pelacak dibaca AI'), findsNothing);
  });

  testWidgets('the switch starts off and saves what the user chose', (
    tester,
  ) async {
    final account = _Account(trackerContext: false);
    await _open(tester, account);

    expect(find.text('Pelacak dibaca AI'), findsOneWidget);
    expect(find.textContaining('Catatanmu tidak pernah ikut'), findsOneWidget);
    final switchFinder = find.descendant(
      of: find.ancestor(
        of: find.text('Pelacak dibaca AI'),
        matching: find.byType(Row),
      ),
      matching: find.byType(Switch),
    );
    expect(tester.widget<Switch>(switchFinder.first).value, isFalse);

    await tester.tap(switchFinder.first);
    await tester.pump();
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(account.sent, [true]);
    expect(account.preferences.trackerContextEnabled, isTrue);
  });
}
