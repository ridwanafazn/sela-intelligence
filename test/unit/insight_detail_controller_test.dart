import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/insights/insight_detail_controller.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/insights/insight_repository.dart';

InsightDetail _insight(String id, {String feedback = 'none'}) =>
    InsightDetail.fromJson({
      'id': id,
      'title': 'Insight $id',
      'feedback': {'status': feedback},
    });

class _Repo implements InsightRepository {
  final reads = <String>[];
  Object? getError;
  Object? feedbackError;
  Object? deleteError;
  final deleted = <String>[];
  Completer<InsightDetail>? feedbackGate;

  @override
  Future<InsightDetail> get(String id) async {
    reads.add(id);
    final error = getError;
    if (error is ApiException) throw error;
    return _insight(id);
  }

  @override
  Future<InsightDetail> feedback({
    required String id,
    required String action,
    String? note,
  }) async {
    final gate = feedbackGate;
    if (gate != null) return gate.future;
    final error = feedbackError;
    if (error is ApiException) throw error;
    return _insight(
      id,
      feedback: action == 'confirm' ? 'confirmed' : 'rejected',
    );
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
    overrides: [insightRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(insightDetailProvider(id), (_, _) {});
  return container;
}

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

void main() {
  test('reads the insight by its id', () async {
    final repo = _Repo();
    final container = _container(repo, 'i1');

    final state = await container.read(insightDetailProvider('i1').future);

    expect(state.insight?.id, 'i1');
    expect(state.error, isNull);
    expect(repo.reads, ['i1']);
  });

  test('a failed read is a message, and a retry reads again', () async {
    final repo = _Repo()..getError = _offline;
    final container = _container(repo, 'i1');

    final first = await container.read(insightDetailProvider('i1').future);
    expect(first.insight, isNull);
    expect(first.error, contains('Tidak bisa terhubung'));

    repo.getError = null;
    container.read(insightDetailProvider('i1').notifier).reload();
    final second = await container.read(insightDetailProvider('i1').future);

    expect(second.insight?.id, 'i1');
    expect(second.error, isNull);
    expect(repo.reads, ['i1', 'i1']);
  });

  test('feedback updates the insight and says what was saved', () async {
    final repo = _Repo();
    final container = _container(repo, 'i1');
    await container.read(insightDetailProvider('i1').future);

    final message = await container
        .read(insightDetailProvider('i1').notifier)
        .feedback('confirm');

    expect(message, 'Insight ditandai sesuai.');
    final state = container.read(insightDetailProvider('i1')).requireValue;
    expect(state.insight?.feedback.status, 'confirmed');
    expect(state.working, isFalse);
  });

  test('a refused feedback keeps the insight and says why', () async {
    final repo = _Repo()..feedbackError = _offline;
    final container = _container(repo, 'i1');
    await container.read(insightDetailProvider('i1').future);

    final message = await container
        .read(insightDetailProvider('i1').notifier)
        .feedback('reject');

    expect(message, contains('Tidak bisa terhubung'));
    final state = container.read(insightDetailProvider('i1')).requireValue;
    expect(state.insight?.feedback.status, 'none');
    expect(state.working, isFalse);
  });

  test('a second feedback waits while the first is on its way', () async {
    final repo = _Repo()..feedbackGate = Completer<InsightDetail>();
    final container = _container(repo, 'i1');
    await container.read(insightDetailProvider('i1').future);
    final controller = container.read(insightDetailProvider('i1').notifier);

    final first = controller.feedback('confirm');
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(insightDetailProvider('i1')).requireValue.working,
      isTrue,
    );
    expect(await controller.feedback('reject'), isNull);

    repo.feedbackGate!.complete(_insight('i1', feedback: 'confirmed'));
    expect(await first, 'Insight ditandai sesuai.');
  });

  test('delete returns null when gone, and the reason when not', () async {
    final repo = _Repo();
    final container = _container(repo, 'i1');
    await container.read(insightDetailProvider('i1').future);
    final controller = container.read(insightDetailProvider('i1').notifier);

    repo.deleteError = _offline;
    expect(await controller.delete(), contains('Tidak bisa terhubung'));
    expect(
      container.read(insightDetailProvider('i1')).requireValue.working,
      isFalse,
    );

    repo.deleteError = null;
    expect(await controller.delete(), isNull);
    expect(repo.deleted, ['i1']);
  });

  test('two insights keep their own state', () async {
    final repo = _Repo();
    final container = _container(repo, 'a');
    container.listen(insightDetailProvider('b'), (_, _) {});

    final a = await container.read(insightDetailProvider('a').future);
    final b = await container.read(insightDetailProvider('b').future);

    expect(a.insight?.id, 'a');
    expect(b.insight?.id, 'b');
  });

  test('a new sign-in never sees the last insight', () async {
    final first = _Repo();
    final a = ProviderContainer(
      overrides: [insightRepositoryProvider.overrideWithValue(first)],
    );
    addTearDown(a.dispose);
    final subscription = a.listen(insightDetailProvider('i1'), (_, _) {});
    await a.read(insightDetailProvider('i1').future);

    // The screen goes away, as it does when the person signs out.
    subscription.close();
    await Future<void>.delayed(Duration.zero);

    final second = _Repo()..getError = _offline;
    final b = ProviderContainer(
      overrides: [insightRepositoryProvider.overrideWithValue(second)],
    );
    addTearDown(b.dispose);
    b.listen(insightDetailProvider('i1'), (_, _) {});
    final state = await b.read(insightDetailProvider('i1').future);

    expect(state.insight, isNull);
  });
}
