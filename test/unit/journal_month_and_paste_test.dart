import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_month_provider.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/journal_revision.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/journal/save_pasted_entry.dart';

import '../helpers/fake_journal_repository.dart';

class _Journals implements JournalRepository {
  final lists = <({String? from, String? to, int limit})>[];
  final created = <Map<String, Object?>>[];
  Object? error;

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    lists.add((from: from, to: to, limit: limit));
    final failure = error;
    if (failure is ApiException) throw failure;
    return JournalPage(
      items: [fakeJournal(id: 'j1')],
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<JournalEntry> create({
    String? title,
    required String content,
    String status = 'active',
    String? entryDate,
    String? idempotencyKey,
  }) async {
    final failure = error;
    if (failure is ApiException) throw failure;
    created.add({
      'content': content,
      'status': status,
      'entryDate': entryDate,
      'key': idempotencyKey,
    });
    return fakeJournal(id: 'new');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProviderContainer _container(_Journals journals) {
  final container = ProviderContainer(
    overrides: [journalRepositoryProvider.overrideWithValue(journals)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('a month asks for its first to its last day', () async {
    final journals = _Journals();
    final container = _container(journals);
    final month = DateTime(2026, 2);
    container.listen(journalMonthProvider(month), (_, _) {});

    final data = await container.read(journalMonthProvider(month).future);

    expect(data.entries.single.id, 'j1');
    expect(data.error, isNull);
    expect(journals.lists.single.from, '2026-02-01');
    expect(journals.lists.single.to, '2026-02-28');
    expect(journals.lists.single.limit, 100);
  });

  test('a failed read is a message, not an exception', () async {
    final journals = _Journals()
      ..error = const ApiException(
        code: 'CONNECTION_ERROR',
        message: 'offline',
      );
    final container = _container(journals);
    final month = DateTime(2026, 12);
    container.listen(journalMonthProvider(month), (_, _) {});

    final data = await container.read(journalMonthProvider(month).future);

    expect(data.error, contains('Tidak bisa terhubung'));
    expect(data.entries, isEmpty);
  });

  test('another month is its own read', () async {
    final journals = _Journals();
    final container = _container(journals);
    final a = DateTime(2026, 11);
    final b = DateTime(2026, 12);
    container.listen(journalMonthProvider(a), (_, _) {});
    container.listen(journalMonthProvider(b), (_, _) {});

    await container.read(journalMonthProvider(a).future);
    await container.read(journalMonthProvider(b).future);

    expect(journals.lists.map((l) => l.from), ['2026-11-01', '2026-12-01']);
  });

  test(
    'a pasted entry is published under its date and tells the lists',
    () async {
      final journals = _Journals();
      final container = _container(journals);
      final before = container.read(journalRevisionProvider);

      await container.read(savePastedEntryProvider)(
        content: 'Tulisan lama',
        entryDate: '2019-05-04',
        idempotencyKey: 'abc',
      );

      expect(journals.created.single, {
        'content': 'Tulisan lama',
        'status': 'active',
        'entryDate': '2019-05-04',
        'key': 'abc',
      });
      expect(container.read(journalRevisionProvider), before + 1);
    },
  );

  test('a refused paste throws and tells nobody', () async {
    final journals = _Journals()
      ..error = const ApiException(code: 'X', message: 'bad');
    final container = _container(journals);
    final before = container.read(journalRevisionProvider);

    await expectLater(
      container.read(savePastedEntryProvider)(
        content: 'x',
        entryDate: '2019-05-04',
        idempotencyKey: 'abc',
      ),
      throwsA(isA<ApiException>()),
    );
    expect(container.read(journalRevisionProvider), before);
  });
}
