import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/journal/journal_editor_controller.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

JournalEntry _entry({
  String id = 'j1',
  int version = 1,
  bool pending = false,
}) => JournalEntry(
  id: id,
  title: 'T',
  content: 'Isi',
  entryDate: '2026-12-01',
  status: 'draft',
  version: version,
  createdAt: DateTime.utc(2026, 12, 1),
  updatedAt: DateTime.utc(2026, 12, 1),
  remoteId: 'remote-$id',
  pendingSync: pending,
);

class _Journals implements JournalRepository {
  ApiException? error;
  final keys = <String?>[];
  final updates = <String>[];

  @override
  Future<JournalEntry> get(String id) async {
    if (error != null) throw error!;
    return _entry(id: id);
  }

  @override
  Future<JournalEntry> create({
    String? title,
    required String content,
    String status = 'active',
    String? entryDate,
    String? idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    if (error != null) throw error!;
    return _entry(id: 'new');
  }

  @override
  Future<JournalEntry> update({
    required String id,
    required int version,
    String? title,
    String? content,
    String? status,
  }) async {
    updates.add('$id@$version:$status');
    if (error != null) throw error!;
    return _entry(id: id, version: version + 1);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Themes implements ThemeRepository {
  final added = <String>[];
  ApiException? error;

  @override
  Future<List<ThemeRef>> forJournal(String journalId) async => [
    ThemeRef(id: 't', name: 'Topik $journalId'),
  ];

  @override
  Future<void> add(String journalId, String name) async {
    if (error != null) throw error!;
    added.add('$journalId:$name');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

({ProviderContainer c, _Journals j, _Themes t}) _setup() {
  final j = _Journals();
  final t = _Themes();
  final c = ProviderContainer(
    overrides: [
      journalRepositoryProvider.overrideWithValue(j),
      themeRepositoryProvider.overrideWithValue(t),
    ],
  );
  addTearDown(c.dispose);
  c.listen(journalEditorProvider, (_, _) {});
  return (c: c, j: j, t: t);
}

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

void main() {
  test('reads an entry, or says why not', () async {
    final s = _setup();
    final ctl = s.c.read(journalEditorProvider.notifier);

    expect(await ctl.load('j1'), isA<EditorLoaded>());

    s.j.error = _offline;
    final failed = await ctl.load('j1');
    expect(failed, isA<EditorLoadFailed>());
    expect(
      (failed as EditorLoadFailed).message,
      contains('Tidak bisa terhubung'),
    );
  });

  test('a new page is created, an existing one saved at its version', () async {
    final s = _setup();
    final ctl = s.c.read(journalEditorProvider.notifier);

    final created = await ctl.save(
      entry: null,
      title: 'T',
      content: 'Isi',
      status: 'draft',
    );
    expect((created as EditorSaved).entry.id, 'new');

    final saved = await ctl.save(
      entry: _entry(version: 3),
      title: 'T',
      content: 'Isi',
      status: 'active',
    );
    expect((saved as EditorSaved).entry.version, 4);
    expect(s.j.updates, ['j1@3:active']);
  });

  test('a retried create keeps its key until one goes through', () async {
    final s = _setup();
    final ctl = s.c.read(journalEditorProvider.notifier);

    s.j.error = _offline;
    await ctl.save(entry: null, title: '', content: 'a', status: 'draft');
    s.j.error = null;
    await ctl.save(entry: null, title: '', content: 'a', status: 'draft');
    await ctl.save(entry: null, title: '', content: 'b', status: 'draft');

    expect(s.j.keys[1], s.j.keys[0]);
    expect(s.j.keys[2], isNot(s.j.keys[0]));
  });

  test('a conflict says the page must be read again', () async {
    final s = _setup();
    final ctl = s.c.read(journalEditorProvider.notifier);
    s.j.error = const ApiException(
      code: 'VERSION_CONFLICT',
      message: 'conflict',
      statusCode: 409,
    );

    final result = await ctl.save(
      entry: _entry(),
      title: 'T',
      content: 'x',
      status: 'draft',
    );

    expect(result, isA<EditorSaveFailed>());
    expect((result as EditorSaveFailed).conflict, isTrue);
    expect(result.message, contains('Muat ulang'));
  });

  test('another failure is a message that does not block saving', () async {
    final s = _setup();
    final ctl = s.c.read(journalEditorProvider.notifier);
    s.j.error = _offline;

    final result = await ctl.save(
      entry: _entry(),
      title: 'T',
      content: 'x',
      status: 'draft',
    );

    expect((result as EditorSaveFailed).conflict, isFalse);
  });

  test('topics belong to the saved page, by its server id', () async {
    final s = _setup();
    final ctl = s.c.read(journalEditorProvider.notifier);

    await ctl.loadTopics(_entry());
    expect(s.c.read(journalEditorProvider).single.name, 'Topik remote-j1');

    expect(await ctl.addTopic(_entry(), 'Kerja'), isNull);
    expect(s.t.added, ['remote-j1:Kerja']);

    s.t.error = _offline;
    expect(await ctl.addTopic(_entry(), 'Lagi'), contains('Tidak bisa'));
  });

  test('a page not on the server yet has no topics to read', () async {
    final s = _setup();
    final ctl = s.c.read(journalEditorProvider.notifier);

    await ctl.loadTopics(_entry(pending: true));

    expect(s.c.read(journalEditorProvider), isEmpty);
  });
}
