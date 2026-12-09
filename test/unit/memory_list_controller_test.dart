import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/memory/memory_list_controller.dart';
import 'package:sela/features/memory/memory_models.dart';
import 'package:sela/features/memory/memory_repository.dart';

final _now = DateTime.utc(2026, 12, 1);

MemoryItem _item(String id, {String status = 'active'}) => MemoryItem(
  id: id,
  content: 'Isi $id',
  category: 'work',
  sensitivity: 'normal',
  status: status,
  confidence: 0.6,
  sourceCount: 1,
  supersedesMemoryId: null,
  lastConfirmedAt: null,
  createdAt: _now,
  updatedAt: _now,
);

/// Answers each `list` call from a queue, so a test decides which one returns
/// first.
class _Repo implements MemoryRepository {
  final pages = <Completer<MemoryPage>>[];
  final calls = <({String status, String? cursor})>[];
  bool consentGranted = false;

  @override
  Future<MemoryPage> list({
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  }) {
    calls.add((status: status, cursor: cursor));
    final completer = Completer<MemoryPage>();
    pages.add(completer);
    return completer.future;
  }

  @override
  Future<MemoryConsent> consent() async => MemoryConsent(
    granted: consentGranted,
    grantedAt: null,
    revokedAt: null,
    updatedAt: null,
  );

  @override
  Future<MemoryConsent> updateConsent(bool granted) async {
    consentGranted = granted;
    return consent();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MemoryPage _page(List<String> ids, {String? next}) => MemoryPage(
  items: [for (final id in ids) _item(id)],
  nextCursor: next,
  hasMore: next != null,
);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _Repo repo;
  late ProviderContainer container;

  setUp(() {
    repo = _Repo();
    container = ProviderContainer(
      overrides: [memoryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  Future<MemoryListController> open() async {
    container.listen(memoryListProvider, (_, _) {});
    await _settle();
    repo.pages.single.complete(_page(['a', 'b'], next: 'c1'));
    await container.read(memoryListProvider.future);
    return container.read(memoryListProvider.notifier);
  }

  test('loads page one, then appends page two under the same filter', () async {
    final controller = await open();
    final next = controller.loadMore();
    await _settle();
    expect(container.read(memoryListProvider).requireValue.loadingMore, isTrue);
    // The list stays on screen while the next page loads.
    expect(container.read(memoryListProvider).requireValue.items, hasLength(2));
    repo.pages.last.complete(_page(['c']));
    expect(await next, isNull);

    final state = container.read(memoryListProvider).requireValue;
    expect(state.items.map((m) => m.id), ['a', 'b', 'c']);
    expect(state.hasMore, isFalse);
    expect(repo.calls.last.cursor, 'c1');
  });

  test('a page that returns after the filter changed is dropped', () async {
    final controller = await open();
    final more = controller.loadMore();
    await _settle();
    final filtered = controller.reload(status: 'candidate');
    await _settle();

    // The newer read answers first, then the old next page limps in.
    repo.pages.last.complete(_page(['x']));
    await filtered;
    repo.pages[1].complete(_page(['stale']));
    await more;

    final state = container.read(memoryListProvider).requireValue;
    expect(state.status, 'candidate');
    expect(state.items.map((m) => m.id), ['x']);
  });

  test('a failed refresh keeps the list and returns a message', () async {
    final controller = await open();
    final result = controller.reload();
    await _settle();
    repo.pages.last.completeError(
      const ApiException(code: 'TIMEOUT', message: 'Koneksi terputus.'),
    );
    expect(await result, isNotNull);

    final state = container.read(memoryListProvider).requireValue;
    expect(state.reloading, isFalse);
    expect(state.items.map((m) => m.id), ['a', 'b']);
  });

  test('the consent switch is kept in the state', () async {
    final controller = await open();
    await controller.setConsent(true);
    expect(
      container.read(memoryListProvider).requireValue.consent?.granted,
      isTrue,
    );
  });
}
