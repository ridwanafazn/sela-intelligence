import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/journal/journal_detail_controller.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/journal_revision.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

JournalEntry _entry({bool pending = false}) => JournalEntry(
  id: 'j1',
  title: 'Catatan',
  content: 'Isi',
  entryDate: '2026-12-01',
  status: 'active',
  version: 1,
  createdAt: DateTime.utc(2026, 12, 1),
  updatedAt: DateTime.utc(2026, 12, 1),
  remoteId: 'remote-1',
  pendingSync: pending,
);

class _Journals implements JournalRepository {
  JournalEntry entry = _entry();
  Object? getError;
  Object? deleteError;
  var gets = 0;
  final deleted = <String>[];

  @override
  Future<JournalEntry> get(String id) async {
    gets++;
    final error = getError;
    if (error is ApiException) throw error;
    return entry;
  }

  @override
  Future<void> delete({required String id, required int version}) async {
    final error = deleteError;
    if (error is ApiException) throw error;
    deleted.add('$id@$version');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Themes implements ThemeRepository {
  var carried = [const ThemeRef(id: 't1', name: 'Kerja')];
  Object? actionError;
  Object? readError;
  final calls = <String>[];

  @override
  Future<List<ThemeRef>> forJournal(String journalId) async {
    final error = readError;
    if (error is ApiException) throw error;
    calls.add('read $journalId');
    return List.of(carried);
  }

  @override
  Future<void> add(String journalId, String name) async {
    final error = actionError;
    if (error is ApiException) throw error;
    calls.add('add $journalId $name');
    carried = [...carried, ThemeRef(id: name, name: name)];
  }

  @override
  Future<void> remove(String journalId, String themeId) async {
    final error = actionError;
    if (error is ApiException) throw error;
    calls.add('remove $journalId $themeId');
    carried = [
      for (final t in carried)
        if (t.id != themeId) t,
    ];
  }

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async =>
      ThemeOverview(
        journalCount: 3,
        themes: [
          ThemeSummary(
            id: 't1',
            name: 'Kerja',
            entryCount: 1,
            lastDate: DateTime.now(),
            entries: const [],
          ),
          ThemeSummary(
            id: 't2',
            name: 'Tidur',
            entryCount: 1,
            lastDate: DateTime.now(),
            entries: const [],
          ),
        ],
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

({ProviderContainer container, _Journals journals, _Themes themes}) _setup({
  Object? getError,
  JournalEntry? entry,
}) {
  final journals = _Journals()..getError = getError;
  if (entry != null) journals.entry = entry;
  final themes = _Themes();
  final container = ProviderContainer(
    overrides: [
      journalRepositoryProvider.overrideWithValue(journals),
      themeRepositoryProvider.overrideWithValue(themes),
    ],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(journalDetailProvider('j1'), (_, _) {});
  return (container: container, journals: journals, themes: themes);
}

Future<JournalDetailState> _loaded(ProviderContainer container) async {
  await container.read(journalDetailProvider('j1').future);
  // The themes come in on their own, a moment later.
  await Future<void>.delayed(Duration.zero);
  return container.read(journalDetailProvider('j1')).requireValue;
}

void main() {
  test('reads the entry, then the themes by the server id', () async {
    final s = _setup();

    final state = await _loaded(s.container);

    expect(state.entry?.id, 'j1');
    expect(state.themes?.map((t) => t.id), ['t1']);
    expect(s.themes.calls, ['read remote-1']);
  });

  test('an entry not on the server yet has no themes section', () async {
    final s = _setup(entry: _entry(pending: true));

    final state = await _loaded(s.container);

    expect(state.entry?.pendingSync, isTrue);
    expect(state.themes, isNull);
    expect(s.themes.calls, isEmpty);
  });

  test('a failed read is a message, and a reload recovers', () async {
    final s = _setup(getError: _offline);
    final first = await s.container.read(journalDetailProvider('j1').future);
    expect(first.error, contains('Tidak bisa terhubung'));
    expect(first.entry, isNull);

    s.journals.getError = null;
    await s.container.read(journalDetailProvider('j1').notifier).reload();
    await Future<void>.delayed(Duration.zero);

    final now = s.container.read(journalDetailProvider('j1')).requireValue;
    expect(now.entry?.id, 'j1');
    expect(now.error, isNull);
  });

  test('a reload that fails keeps the entry on screen', () async {
    final s = _setup();
    await _loaded(s.container);
    s.journals.getError = _offline;

    await s.container.read(journalDetailProvider('j1').notifier).reload();

    final now = s.container.read(journalDetailProvider('j1')).requireValue;
    expect(now.entry?.id, 'j1');
    expect(now.error, contains('Tidak bisa terhubung'));
  });

  test(
    'taking a theme off tells the lists and reads the themes again',
    () async {
      final s = _setup();
      await _loaded(s.container);
      final before = s.container.read(journalRevisionProvider);

      final error = await s.container
          .read(journalDetailProvider('j1').notifier)
          .detach(const ThemeRef(id: 't1', name: 'Kerja'));

      expect(error, isNull);
      expect(s.themes.calls, contains('remove remote-1 t1'));
      final state = s.container.read(journalDetailProvider('j1')).requireValue;
      expect(state.themes, isEmpty);
      expect(state.tagging, isFalse);
      expect(s.container.read(journalRevisionProvider), before + 1);
    },
  );

  test('putting a theme on, and a refusal that leaves it as it was', () async {
    final s = _setup();
    await _loaded(s.container);
    final controller = s.container.read(journalDetailProvider('j1').notifier);

    expect(await controller.attach('Tidur'), isNull);
    expect(
      s.container.read(journalDetailProvider('j1')).requireValue.themes,
      hasLength(2),
    );

    s.themes.actionError = _offline;
    expect(await controller.attach('Makan'), contains('Tidak bisa terhubung'));
    final state = s.container.read(journalDetailProvider('j1')).requireValue;
    expect(state.themes, hasLength(2));
    expect(state.tagging, isFalse);
  });

  test('suggestions leave out themes the entry already has', () async {
    final s = _setup();
    await _loaded(s.container);

    final names = await s.container
        .read(journalDetailProvider('j1').notifier)
        .themeSuggestions();

    expect(names, ['Tidur']);
  });

  test('deleting says it is gone, or why not', () async {
    final s = _setup();
    await _loaded(s.container);
    final controller = s.container.read(journalDetailProvider('j1').notifier);
    final before = s.container.read(journalRevisionProvider);

    s.journals.deleteError = _offline;
    final refused = await controller.delete();
    expect(refused.deleted, isFalse);
    expect(refused.message, contains('Tidak bisa terhubung'));

    s.journals.deleteError = null;
    final done = await controller.delete();
    expect(done.deleted, isTrue);
    expect(s.journals.deleted, ['j1@1']);
    expect(s.container.read(journalRevisionProvider), before + 1);
  });

  test('two entries keep their own state', () async {
    final s = _setup();
    s.container.listen(journalDetailProvider('j2'), (_, _) {});

    final a = await s.container.read(journalDetailProvider('j1').future);
    final b = await s.container.read(journalDetailProvider('j2').future);

    expect(a.entry, isNotNull);
    expect(b.entry, isNotNull);
    expect(s.journals.gets, 2);
  });
}
