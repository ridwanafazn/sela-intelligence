// Browser preview of the real screens with synthetic data. No server, no
// account, no journal content of any real person.
//
//   flutter build web -t lib/demo/main_demo.dart
//
// Switches: --dart-define=LOGGED_OUT=true, --dart-define=SKIP_SPLASH=true,
// --dart-define=TEXT_SCALE=1.3, --dart-define=LOCKED=true (PIN 2580),
// --dart-define=DAY_ONE=true (one entry, themes not yet allowed)
// --dart-define=NATIVE=true keeps the phone's real notifications and secure
// settings, for testing them on an emulator.
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../app/app.dart';
import '../app/splash_screen.dart';
import '../core/auth/auth_models.dart';
import '../core/auth/token_store.dart';
import '../core/device/device_store.dart';
import '../core/notifications/notification_service.dart';
import '../core/offline/local_journal_store_memory.dart';
import '../core/offline/local_store_provider.dart';
import '../core/providers.dart';
import '../features/steps/step_repository.dart';
import '../features/timeline/timeline_repository.dart';
import '../features/companion/companion_repository.dart';
import '../features/insights/insight_repository.dart';
import '../features/journal/journal_analysis_repository.dart';
import '../features/journal/journal_repository.dart';
import '../features/journal/offline_journal_repository.dart';
import '../features/memory/memory_repository.dart';
import '../features/profile/account_repository.dart';
import '../features/search/search_repository.dart';
import '../features/themes/theme_repository.dart';
import '../features/trackers/tracker_repository.dart';
import 'demo_data.dart';

const _loggedOut = bool.fromEnvironment('LOGGED_OUT');
const _skipSplash = bool.fromEnvironment('SKIP_SPLASH');
const _textScale = String.fromEnvironment('TEXT_SCALE');
const _locked = bool.fromEnvironment('LOCKED');
const _native = bool.fromEnvironment('NATIVE');
const _dayOne = bool.fromEnvironment('DAY_ONE');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter web paints to a canvas; this exposes the labels to browser tools.
  SemanticsBinding.instance.ensureSemantics();
  await initializeDateFormatting('id_ID');

  final tokens = MemoryTokenStore();
  if (!_loggedOut) {
    await tokens.write(
      TokenPair(
        accessToken: 'demo',
        refreshToken: 'demo',
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      ),
    );
  }
  // As main.dart does, so scheduled notifications know their icon.
  if (_native) await createNotificationService().initialize();
  final journals = DemoJournalRepository(dayOne: _dayOne);

  Widget app = ProviderScope(
    overrides: [
      tokenStoreProvider.overrideWithValue(tokens),
      if (!_native)
        deviceStoreProvider.overrideWithValue(
          MemoryDeviceStore({
            if (_locked)
              DeviceStore.lockKey:
                  'demo:${sha256.convert(utf8.encode('demo:2580'))}',
          }),
        ),
      authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
      journalRepositoryProvider.overrideWithValue(journals),
      remoteJournalRepositoryProvider.overrideWithValue(journals),
      localJournalStoreProvider.overrideWithValue(
        MemoryJournalStore(available: false),
      ),
      insightRepositoryProvider.overrideWithValue(
        DemoInsightRepository(empty: _dayOne),
      ),
      companionRepositoryProvider.overrideWithValue(
        DemoCompanionRepository(empty: _dayOne),
      ),
      memoryRepositoryProvider.overrideWithValue(DemoMemoryRepository()),
      searchRepositoryProvider.overrideWithValue(DemoSearchRepository()),
      accountRepositoryProvider.overrideWithValue(
        DemoAccountRepository(themesAllowed: !_dayOne),
      ),
      themeRepositoryProvider.overrideWithValue(
        DemoThemeRepository(journals, empty: _dayOne),
      ),
      journalAnalysisRepositoryProvider.overrideWithValue(
        DemoAnalysisRepository(),
      ),
      trackerRepositoryProvider.overrideWithValue(DemoTrackerRepository()),
      stepRepositoryProvider.overrideWithValue(
        DemoStepRepository(empty: _dayOne),
      ),
      timelineRepositoryProvider.overrideWithValue(
        DemoTimelineRepository(empty: _dayOne),
      ),
      if (!_native)
        notificationServiceProvider.overrideWithValue(
          DemoNotificationService(),
        ),
      if (_skipSplash)
        splashDoneProvider.overrideWithValue(ValueNotifier(true)),
    ],
    child: const SelaApp(),
  );

  final scale = double.tryParse(_textScale);
  if (scale != null) {
    app = MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: app,
    );
  }
  runApp(app);
}
