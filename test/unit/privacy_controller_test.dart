import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/journal/journal_revision.dart';
import 'package:sela/features/privacy/privacy_controller.dart';
import 'package:sela/features/profile/account_models.dart';
import 'package:sela/features/profile/account_repository.dart';

PrivacyPreferences _prefs({
  String mode = 'journals_and_memories',
  bool memory = true,
  bool? themes,
  bool? trackers,
}) => PrivacyPreferences(
  aiContextMode: mode,
  memoryExtractionEnabled: memory,
  sensitiveMemoryGranted: false,
  adultConfirmed: true,
  termsVersion: '2026-11-21',
  privacyVersion: '2026-11-21',
  updatedAt: DateTime.utc(2026, 12, 9),
  themeExtractionEnabled: themes,
  trackerContextEnabled: trackers,
);

class _Account implements AccountRepository {
  _Account(this.current);

  PrivacyPreferences current;
  Object? readError;
  Object? saveError;
  int reads = 0;
  final saves = <Map<String, Object?>>[];

  @override
  Future<PrivacyPreferences> privacy() async {
    reads++;
    final error = readError;
    if (error is ApiException) throw error;
    return current;
  }

  @override
  Future<PrivacyPreferences> updatePrivacy({
    String? aiContextMode,
    bool? memoryExtractionEnabled,
    bool? themeExtractionEnabled,
    bool? trackerContextEnabled,
    bool? profileContextEnabled,
  }) async {
    final error = saveError;
    if (error is ApiException) throw error;
    saves.add({
      'mode': aiContextMode,
      'memory': memoryExtractionEnabled,
      'themes': themeExtractionEnabled,
      'trackers': trackerContextEnabled,
    });
    return current = _prefs(
      mode: aiContextMode ?? current.aiContextMode,
      memory: memoryExtractionEnabled ?? current.memoryExtractionEnabled,
      themes: themeExtractionEnabled,
      trackers: trackerContextEnabled,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProviderContainer _container(_Account account) {
  final container = ProviderContainer(
    overrides: [accountRepositoryProvider.overrideWithValue(account)],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(privacyProvider, (_, _) {});
  return container;
}

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

void main() {
  test('starts from what the server has', () async {
    final container = _container(
      _Account(_prefs(mode: 'journals', memory: false, themes: true)),
    );

    final state = await container.read(privacyProvider.future);

    expect(state.mode, 'journals');
    expect(state.memoryExtraction, isFalse);
    expect(state.themeExtraction, isTrue);
    expect(state.trackerContext, isNull);
  });

  test('a failed read is a message, and a retry reads again', () async {
    final account = _Account(_prefs())..readError = _offline;
    final container = _container(account);

    final first = await container.read(privacyProvider.future);
    expect(first.error, contains('Tidak bisa terhubung'));
    expect(first.preferences, isNull);

    account.readError = null;
    container.read(privacyProvider.notifier).reload();
    final second = await container.read(privacyProvider.future);

    expect(second.error, isNull);
    expect(second.preferences, isNotNull);
    expect(account.reads, 2);
  });

  test('edits stay on the phone until saved', () async {
    final account = _Account(_prefs(themes: false, trackers: false));
    final container = _container(account);
    await container.read(privacyProvider.future);
    container.read(privacyProvider.notifier)
      ..setMode('none')
      ..setMemoryExtraction(false)
      ..setThemeExtraction(true)
      ..setTrackerContext(true);

    final state = container.read(privacyProvider).requireValue;
    expect(state.mode, 'none');
    expect(state.memoryExtraction, isFalse);
    expect(state.themeExtraction, isTrue);
    expect(state.trackerContext, isTrue);
    expect(account.saves, isEmpty);
  });

  test('saving sends every choice, then lets the home card know', () async {
    final account = _Account(_prefs(themes: false, trackers: false));
    final container = _container(account);
    await container.read(privacyProvider.future);
    final controller = container.read(privacyProvider.notifier)
      ..setMode('journals')
      ..setTrackerContext(true);
    final before = container.read(journalRevisionProvider);

    final message = await controller.save();

    expect(message, 'Pengaturan privasi disimpan.');
    expect(account.saves.single, {
      'mode': 'journals',
      'memory': true,
      'themes': false,
      'trackers': true,
    });
    final state = container.read(privacyProvider).requireValue;
    expect(state.saving, isFalse);
    expect(state.trackerContext, isTrue);
    expect(container.read(journalRevisionProvider), before + 1);
  });

  test('a refused save says why and keeps the edits', () async {
    final account = _Account(_prefs())..saveError = _offline;
    final container = _container(account);
    await container.read(privacyProvider.future);
    final controller = container.read(privacyProvider.notifier)
      ..setMode('none');

    final message = await controller.save();

    expect(message, contains('Tidak bisa terhubung'));
    final state = container.read(privacyProvider).requireValue;
    expect(state.mode, 'none');
    expect(state.saving, isFalse);
  });

  test('agreeing to the terms updates what the screen knows', () async {
    final container = _container(_Account(_prefs()));
    await container.read(privacyProvider.future);

    container
        .read(privacyProvider.notifier)
        .consentSaved(
          PrivacyPreferences(
            aiContextMode: 'journals_and_memories',
            memoryExtractionEnabled: true,
            sensitiveMemoryGranted: false,
            adultConfirmed: true,
            termsVersion: 'baru',
            privacyVersion: 'baru',
            updatedAt: DateTime.utc(2026, 12, 10),
          ),
        );

    expect(
      container.read(privacyProvider).requireValue.preferences?.termsVersion,
      'baru',
    );
  });
}
