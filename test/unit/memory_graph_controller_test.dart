import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/memory/memory_graph_controller.dart';
import 'package:sela/features/memory/memory_models.dart';
import 'package:sela/features/memory/memory_repository.dart';

MemoryItem _item(String id) =>
    MemoryItem.fromJson({'id': id, 'content': 'Isi $id'});

class _Repo implements MemoryRepository {
  Object? listError;
  final failingDetails = <String>{};
  final detailReads = <String>[];
  var lists = 0;

  @override
  Future<MemoryPage> list({
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  }) async {
    lists++;
    final error = listError;
    if (error is ApiException) throw error;
    return MemoryPage(
      items: [_item('a'), _item('b'), _item('c')],
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<MemoryDetail> get(String id) async {
    detailReads.add(id);
    if (failingDetails.contains(id)) {
      throw const ApiException(code: 'X', message: 'bad');
    }
    return MemoryDetail.fromJson({'id': id, 'content': 'Isi $id'});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProviderContainer _container(_Repo repo) {
  final container = ProviderContainer(
    overrides: [memoryRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(memoryGraphProvider, (_, _) {});
  return container;
}

void main() {
  test('reads the memories and the detail of each', () async {
    final repo = _Repo();
    final container = _container(repo);

    final state = await container.read(memoryGraphProvider.future);

    expect(state.items.map((i) => i.id), ['a', 'b', 'c']);
    expect(state.details.keys, containsAll(['a', 'b', 'c']));
    expect(state.error, isNull);
  });

  test('one failed detail never hides the graph', () async {
    final repo = _Repo()..failingDetails.add('b');
    final container = _container(repo);

    final state = await container.read(memoryGraphProvider.future);

    expect(state.items, hasLength(3));
    expect(state.details.keys, unorderedEquals(['a', 'c']));
    expect(state.error, isNull);
  });

  test('a failed list is a message, and a reload reads again', () async {
    final repo = _Repo()
      ..listError = const ApiException(
        code: 'CONNECTION_ERROR',
        message: 'offline',
      );
    final container = _container(repo);

    final first = await container.read(memoryGraphProvider.future);
    expect(first.error, contains('Tidak bisa terhubung'));
    expect(first.items, isEmpty);

    repo.listError = null;
    container.read(memoryGraphProvider.notifier).reload();
    final second = await container.read(memoryGraphProvider.future);

    expect(second.error, isNull);
    expect(second.items, hasLength(3));
    expect(repo.lists, 2);
  });
}
