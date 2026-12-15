import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/demo/demo_data.dart';
import 'package:sela/features/insights/insight_repository.dart';
import 'package:sela/features/insights/insights_screen.dart';
import 'package:sela/features/themes/theme_repository.dart';
import 'package:sela/features/timeline/timeline_repository.dart';
import 'package:sela/features/trackers/tracker_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('Pola holds themes, the life line and the habits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
          insightRepositoryProvider.overrideWithValue(DemoInsightRepository()),
          themeRepositoryProvider.overrideWithValue(
            DemoThemeRepository(DemoJournalRepository()),
          ),
          timelineRepositoryProvider.overrideWithValue(
            DemoTimelineRepository(),
          ),
          deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
          trackerRepositoryProvider.overrideWithValue(DemoTrackerRepository()),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const InsightsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buat insight'), findsOneWidget);
    expect(find.text('Langkahku'), findsNothing);

    await tester.tap(find.text('Hidup'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tambah momen'), findsOneWidget);
    expect(find.text('Buat insight'), findsNothing);

    await tester.tap(find.text('Kebiasaan'));
    await tester.pumpAndSettle();
    expect(find.text('Langkahku'), findsOneWidget);
    expect(find.byTooltip('Buat pelacak'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
