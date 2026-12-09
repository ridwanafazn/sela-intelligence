import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/journal/journal_list_controller.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';

final _now = DateTime.utc(2026, 12, 1);

JournalEntry _entry(String id) => JournalEntry(
  id: id,
  title: 'Judul $id',
  content: 'Isi $id',
  entryDate: '2026-12-01',
  status: 'published',
  version: 1,
  createdAt: _now,
  updatedAt: _now,
);

JournalPage _page(List<String> ids, {String? next}) => JournalPage(
  items: [for (final id in ids) _entry(id)],
  nextCursor: next,
  hasMore: next != null,
);

/// Each `list` call waits for the test to answer it.
class _Repo implements JournalRepository {
  final answers = <Completer<JournalPage>>[];
  final cursors = <String?>[];

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) {
    cursors.add(cursor);
    final answer = Completer<JournalPage>();
    answers.add(answer);
    return answer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _Repo repo;
  late ProviderContainer container;

  setUp(() {
    repo = _Repo();
    container = ProviderContainer(
      overrides: [journalRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  Future<ProviderSubscription<AsyncValue<JournalListState>>> open() async {
    final subscription = container.listen(journalListProvider, (_, _) {});
    await _settle();
    repo.answers.single.complete(_page(['a', 'b'], next: 'c1'));
    await container.read(journalListProvider.future);
    return subscription;
  }

  JournalListController controller() =>
      container.read(journalListProvider.notifier);
  JournalListState state() => container.read(journalListProvider).requireValue;

  test(
    'page two is appended after page one, nothing blanks in between',
    () async {
      await open();
      final more = controller().loadMore();
      await _settle();
      expect(state().loadingMore, isTrue);
      expect(state().items, hasLength(2));

      repo.answers.last.complete(_page(['c']));
      await more;
      expect(state().items.map((e) => e.id), ['a', 'b', 'c']);
      expect(state().hasMore, isFalse);
      expect(repo.cursors.last, 'c1');
    },
  );

  test(
    'a change during a load costs exactly one more read afterwards',
    () async {
      await open();
      final more = controller().loadMore();
      await _settle();

      // Two changes land while the page is loading: still one fresh read.
      unawaited(controller().reload());
      unawaited(controller().reload());
      expect(repo.answers, hasLength(2));

      repo.answers[1].complete(_page(['c']));
      await more;
      await _settle();
      expect(repo.answers, hasLength(3));
      expect(repo.cursors.last, isNull);

      repo.answers[2].complete(_page(['z']));
      await _settle();
      expect(state().items.map((e) => e.id), ['z']);
      expect(state().reloading, isFalse);
    },
  );

  test('a failed refresh keeps the entries and says why', () async {
    await open();
    final result = controller().reload();
    await _settle();
    repo.answers.last.completeError(StateError('offline'));
    await result;

    expect(state().items.map((e) => e.id), ['a', 'b']);
    expect(state().error, isNotNull);
    expect(state().reloading, isFalse);
  });

  test(
    'leaving the screen drops the list, so the next visit reads afresh',
    () async {
      final subscription = await open();
      expect(state().items, hasLength(2));
      subscription.close();
      await _settle();

      // Someone else signs in and opens the home screen.
      container.listen(journalListProvider, (_, _) {});
      await _settle();
      expect(container.read(journalListProvider).isLoading, isTrue);
      expect(container.read(journalListProvider).value, isNull);
      expect(repo.answers, hasLength(2));
    },
  );
}
