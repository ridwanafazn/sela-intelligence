import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/prototype/prototype_app.dart';
import 'package:sela/prototype/splash.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(const PrototypeApp());
    await tester.pumpAndSettle();
  }

  testWidgets('the splash plays, then hands over to home', (tester) async {
    await tester.pumpWidget(const PrototypeApp());
    expect(find.byType(SplashIntro), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(SplashIntro), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(SplashIntro), findsNothing);
    expect(find.text('Tulis'), findsOneWidget);
  });

  testWidgets('the splash does not stall when animations are off', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await start(tester);
    expect(find.text('Tulis'), findsOneWidget);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('prototype fits a 360 dp phone at text scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await start(tester);
      await tester.tap(find.byTooltip('Mode gelap'));
      await tester.pumpAndSettle();

      // The recent entries are one card, so scroll to the row before tapping.
      await tester.scrollUntilVisible(
        find.text('Menunda lagi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Menunda lagi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menunda lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Detail jurnal'), findsOneWidget);
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Insight'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Jawab di jurnal'), 200);
      await tester.ensureVisible(find.text('Jawab di jurnal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jawab di jurnal'));
      await tester.pumpAndSettle();
      expect(find.text('Selesai'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a new page shows up on the home screen', (tester) async {
    await start(tester);
    await tester.tap(find.text('Tulis'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Halaman uji');
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Halaman uji'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Halaman uji'), findsOneWidget);
  });
}
