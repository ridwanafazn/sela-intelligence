import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/features/journal/home_themes_controller.dart';
import 'package:sela/features/profile/account_models.dart';
import 'package:sela/features/profile/account_repository.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

PrivacyPreferences _prefs({required bool themes}) => PrivacyPreferences(
  aiContextMode: 'journals_and_memories',
  memoryExtractionEnabled: true,
  sensitiveMemoryGranted: false,
  adultConfirmed: true,
  termsVersion: 'v',
  privacyVersion: 'v',
  updatedAt: DateTime.utc(2026, 12, 9),
  themeExtractionEnabled: themes,
);

class _Account implements AccountRepository {
  var themes = false;
  Object? updateError;
  var reads = 0;

  @override
  Future<PrivacyPreferences> privacy() async {
    reads++;
    return _prefs(themes: themes);
  }

  @override
  Future<PrivacyPreferences> updatePrivacy({
    String? aiContextMode,
    bool? memoryExtractionEnabled,
    bool? themeExtractionEnabled,
    bool? trackerContextEnabled,
    bool? profileContextEnabled,
  }) async {
    final error = updateError;
    if (error is ApiException) throw error;
    themes = themeExtractionEnabled ?? themes;
    return _prefs(themes: themes);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Themes implements ThemeRepository {
  var supported = true;
  ApiException? error;
  var calls = 0;

  /// How many entries carry themes yet.
  var marks = 2;

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async {
    calls++;
    final failure = error;
    if (failure != null) throw failure;
    return ThemeOverview(
      journalCount: 2,
      supported: supported,
      themes: [
        ThemeSummary(
          id: 't1',
          name: 'Kerja',
          entryCount: 2,
          lastDate: DateTime.now(),
          entries: [
            for (var i = 0; i < marks; i++)
              ThemeMark(journalId: 'j$i', date: DateTime.now()),
          ],
        ),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

({
  ProviderContainer container,
  _Account account,
  _Themes themes,
  MemoryDeviceStore device,
})
_setup() {
  final account = _Account();
  final themes = _Themes();
  final device = MemoryDeviceStore();
  final container = ProviderContainer(
    overrides: [
      accountRepositoryProvider.overrideWithValue(account),
      themeRepositoryProvider.overrideWithValue(themes),
      deviceStoreProvider.overrideWithValue(device),
    ],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(homeThemesProvider, (_, _) {});
  return (
    container: container,
    account: account,
    themes: themes,
    device: device,
  );
}

HomeThemesState _now(ProviderContainer container) =>
    container.read(homeThemesProvider);

void main() {
  test('starts with no card until the themes are in', () {
    final s = _setup();

    expect(_now(s.container).overview, isNull);
    expect(_now(s.container).privacy, isNull);
    expect(_now(s.container).askDismissed, isTrue);
  });

  test(
    'loading brings in the themes, the privacy choice and the question',
    () async {
      final s = _setup();

      await s.container.read(homeThemesProvider.notifier).load();

      final state = _now(s.container);
      expect(state.overview?.themes, hasLength(1));
      expect(state.privacy?.themeExtractionEnabled, isFalse);
      expect(state.askDismissed, isFalse);
    },
  );

  test('a closed question stays closed', () async {
    final s = _setup();
    await s.container.read(homeThemesProvider.notifier).dismissAsk();

    expect(s.device.values[DeviceStore.themeAskKey], '1');
    expect(_now(s.container).askDismissed, isTrue);

    await s.container.read(homeThemesProvider.notifier).load();
    expect(_now(s.container).askDismissed, isTrue);
  });

  test('a server without themes shows no card', () async {
    final s = _setup()..themes.supported = false;

    await s.container.read(homeThemesProvider.notifier).load();

    expect(_now(s.container).overview, isNull);
  });

  test('a failed reload keeps what was already shown', () async {
    final s = _setup();
    final controller = s.container.read(homeThemesProvider.notifier);
    await controller.load();

    s.themes.error = const ApiException(code: 'X', message: 'bad');
    await controller.load();

    expect(_now(s.container).overview, isNotNull);
  });

  test('allowing switches reading on, then looks for the themes', () async {
    final s = _setup();
    final controller = s.container.read(homeThemesProvider.notifier);
    await controller.load();

    final message = await controller.allow();

    expect(message, contains('Diizinkan'));
    expect(s.account.themes, isTrue);
    expect(_now(s.container).privacy?.themeExtractionEnabled, isTrue);
    expect(_now(s.container).allowing, isFalse);
  });

  test('a refused allow says why', () async {
    final s = _setup()
      ..account.updateError = const ApiException(
        code: 'CONNECTION_ERROR',
        message: 'offline',
      );

    final message = await s.container.read(homeThemesProvider.notifier).allow();

    expect(message, contains('Tidak bisa terhubung'));
    expect(_now(s.container).allowing, isFalse);
    expect(s.account.themes, isFalse);
  });

  test('following looks again until every recent entry has its themes', () {
    fakeAsync((async) {
      final s = _setup();
      s.account.themes = true;
      final controller = s.container.read(homeThemesProvider.notifier);
      controller.load();
      async.flushMicrotasks();
      final first = s.themes.calls;

      controller.follow();
      async.elapse(const Duration(seconds: 4));
      async.flushMicrotasks();
      // Both entries already carry themes, so one more look ends it.
      final afterOne = s.themes.calls;
      async.elapse(const Duration(seconds: 20));
      async.flushMicrotasks();

      expect(afterOne, first + 1);
      expect(s.themes.calls, afterOne);
    });
  });

  test('following stops when the screen goes away', () {
    fakeAsync((async) {
      final account = _Account()..themes = true;
      final themes = _Themes()..marks = 0;
      final container = ProviderContainer(
        overrides: [
          accountRepositoryProvider.overrideWithValue(account),
          themeRepositoryProvider.overrideWithValue(themes),
          deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
        ],
      );
      final subscription = container.listen(homeThemesProvider, (_, _) {});
      final controller = container.read(homeThemesProvider.notifier);
      controller.load();
      async.flushMicrotasks();
      // No entry has its themes yet in this case, so it keeps looking.
      controller.follow();
      async.elapse(const Duration(seconds: 8));
      async.flushMicrotasks();
      expect(themes.calls, greaterThan(1));
      final before = themes.calls;

      subscription.close();
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 60));
      async.flushMicrotasks();

      expect(themes.calls, before);
      container.dispose();
    });
  });
}
