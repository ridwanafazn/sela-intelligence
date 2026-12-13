import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'step_models.dart';
import 'step_repository.dart';

final stepsProvider = AsyncNotifierProvider<StepsController, List<SavedStep>>(
  StepsController.new,
);

/// Owns the saved steps. Every change returns null, or what to tell the user.
class StepsController extends AsyncNotifier<List<SavedStep>> {
  @override
  Future<List<SavedStep>> build() async {
    // A different person signing in starts from nothing.
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.me?.user.id),
    );
    if (userId == null) return const [];
    return _repo.list();
  }

  StepRepository get _repo => ref.read(stepRepositoryProvider);

  Future<String?> add(String text, {String? insightId}) =>
      _change(() => _repo.create(text, insightId: insightId));

  Future<String?> finish(SavedStep step, {String? note}) =>
      _change(() => _repo.update(step.id, status: 'done', note: note));

  Future<String?> drop(SavedStep step) =>
      _change(() => _repo.update(step.id, status: 'dropped'));

  Future<String?> later(SavedStep step) =>
      _change(() => _repo.update(step.id, later: true));

  Future<String?> remove(SavedStep step) =>
      _change(() => _repo.delete(step.id));

  Future<String?> _change(Future<Object?> Function() change) async {
    try {
      await change();
      final list = await _repo.list();
      if (ref.mounted) state = AsyncData(list);
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    }
  }
}
