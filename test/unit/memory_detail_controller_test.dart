import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/memory/memory_models.dart';
import 'package:sela/features/memory/memory_repository.dart';
import 'package:sela/features/memory/memory_detail_controller.dart';

MemoryDetail _memory(String id, {String status = 'active', String? text}) =>
    MemoryDetail.fromJson({
      'id': id,
      'content': text ?? 'Isi $id',
      'status': status,
    });

class _Repo implements MemoryRepository {
  final reads = <String>[];
  final feedbackIds = <String>[];
  final deleted = <String>[];
  Object? getError;
  Object? feedbackError;
  Object? deleteError;

  @override
  Future<MemoryDetail> get(String id) async {
    reads.add(id);
    final error = getError;
    if (error is ApiException) throw error;
    return _memory(id);
  }

  @override
  Future<MemoryDetail> feedback({
    required String id,
    required String action,
    String? correctedContent,
  }) async {
    final error = feedbackError;
    if (error is ApiException) throw error;
    feedbackIds.add(id);
    // A correction replaces the memory with a new one.
    return action == 'correct'
        ? _memory('$id-v2', text: correctedContent)
        : _memory(id, status: action == 'reject' ? 'rejected' : 'active');
  }

  @override
  Future<void> delete(String id) async {
    final error = deleteError;
    if (error is ApiException) throw error;
    deleted.add(id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProviderContainer _container(_Repo repo, String id) {
  final container = ProviderContainer(
    overrides: [memoryRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(memoryDetailProvider(id), (_, _) {});
  return container;
}

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

void main() {
  test('reads the memory by its id', () async {
    final repo = _Repo();
    final container = _container(repo, 'm1');

    final state = await container.read(memoryDetailProvider('m1').future);

    expect(state.memory?.id, 'm1');
    expect(state.changed, isFalse);
    expect(repo.reads, ['m1']);
  });

  test('a failed read is a message, and a retry reads again', () async {
    final repo = _Repo()..getError = _offline;
    final container = _container(repo, 'm1');

    final first = await container.read(memoryDetailProvider('m1').future);
    expect(first.error, contains('Tidak bisa terhubung'));

    repo.getError = null;
    container.read(memoryDetailProvider('m1').notifier).reload();
    final second = await container.read(memoryDetailProvider('m1').future);

    expect(second.memory?.id, 'm1');
    expect(repo.reads, ['m1', 'm1']);
  });

  test('a feedback marks the memory changed and says what was saved', () async {
    final container = _container(_Repo(), 'm1');
    await container.read(memoryDetailProvider('m1').future);

    final message = await container
        .read(memoryDetailProvider('m1').notifier)
        .feedback('reject');

    expect(message, 'Memory ditolak.');
    final state = container.read(memoryDetailProvider('m1')).requireValue;
    expect(state.memory?.status, 'rejected');
    expect(state.changed, isTrue);
    expect(state.working, isFalse);
  });

  test('after a correction, later actions use the new id', () async {
    final repo = _Repo();
    final container = _container(repo, 'm1');
    await container.read(memoryDetailProvider('m1').future);
    final controller = container.read(memoryDetailProvider('m1').notifier);

    final message = await controller.feedback(
      'correct',
      correctedContent: 'Isi baru',
    );
    expect(message, 'Memory dikoreksi.');
    expect(
      container.read(memoryDetailProvider('m1')).requireValue.memory?.id,
      'm1-v2',
    );

    await controller.feedback('confirm');
    expect(repo.feedbackIds, ['m1', 'm1-v2']);

    expect(await controller.delete(), isNull);
    expect(repo.deleted, ['m1-v2']);
  });

  test('a refused feedback keeps the memory and says why', () async {
    final repo = _Repo()..feedbackError = _offline;
    final container = _container(repo, 'm1');
    await container.read(memoryDetailProvider('m1').future);

    final message = await container
        .read(memoryDetailProvider('m1').notifier)
        .feedback('confirm');

    expect(message, contains('Tidak bisa terhubung'));
    final state = container.read(memoryDetailProvider('m1')).requireValue;
    expect(state.changed, isFalse);
    expect(state.working, isFalse);
  });

  test('a refused delete says why and leaves the buttons usable', () async {
    final repo = _Repo()..deleteError = _offline;
    final container = _container(repo, 'm1');
    await container.read(memoryDetailProvider('m1').future);

    final error = await container
        .read(memoryDetailProvider('m1').notifier)
        .delete();

    expect(error, contains('Tidak bisa terhubung'));
    expect(
      container.read(memoryDetailProvider('m1')).requireValue.working,
      isFalse,
    );
  });

  test('two memories keep their own state', () async {
    final container = _container(_Repo(), 'a');
    container.listen(memoryDetailProvider('b'), (_, _) {});

    final a = await container.read(memoryDetailProvider('a').future);
    final b = await container.read(memoryDetailProvider('b').future);

    expect(a.memory?.id, 'a');
    expect(b.memory?.id, 'b');
  });
}
