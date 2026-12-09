import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'insight_models.dart';
import 'insight_repository.dart';

/// One insight as its detail screen shows it. [working] is true while a
/// feedback or a delete is on its way, so the buttons wait.
class InsightDetailState {
  const InsightDetailState({this.insight, this.error, this.working = false});

  final InsightDetail? insight;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;
  final bool working;

  InsightDetailState copyWith({InsightDetail? insight, bool? working}) {
    return InsightDetailState(
      insight: insight ?? this.insight,
      error: error,
      working: working ?? this.working,
    );
  }
}

/// Dropped with the screen, per insight id, so one person's insight is never
/// kept for the next person to sign in on this phone.
final insightDetailProvider = AsyncNotifierProvider.autoDispose
    .family<InsightDetailController, InsightDetailState, String>(
      InsightDetailController.new,
    );

class InsightDetailController extends AsyncNotifier<InsightDetailState> {
  InsightDetailController(this.id);

  final String id;

  InsightRepository get _repo => ref.read(insightRepositoryProvider);

  @override
  Future<InsightDetailState> build() async {
    try {
      return InsightDetailState(insight: await _repo.get(id));
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return InsightDetailState(error: error.userMessage);
    } catch (_) {
      return const InsightDetailState(error: 'Tidak bisa memuat insight.');
    }
  }

  InsightDetailState get _current => state.requireValue;

  /// The retry after a failed read.
  void reload() => ref.invalidateSelf();

  /// Saves the person's answer to the insight. Returns the message to show:
  /// what was saved, or why it was not. Null when one is already on its way.
  Future<String?> feedback(String action, {String? note}) async {
    if (!state.hasValue || _current.working) return null;
    state = AsyncData(_current.copyWith(working: true));
    try {
      final updated = await _repo.feedback(id: id, action: action, note: note);
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(insight: updated, working: false));
      }
      return switch (action) {
        'confirm' => 'Insight ditandai sesuai.',
        'correct' => 'Koreksi tersimpan.',
        _ => 'Insight ditolak.',
      };
    } on ApiException catch (error) {
      if (ref.mounted) state = AsyncData(_current.copyWith(working: false));
      return error.userMessage;
    }
  }

  /// Deletes the insight. Null when it is gone; otherwise why it is not.
  Future<String?> delete() async {
    if (!state.hasValue) return null;
    state = AsyncData(_current.copyWith(working: true));
    try {
      await _repo.delete(id);
      return null;
    } on ApiException catch (error) {
      if (ref.mounted) state = AsyncData(_current.copyWith(working: false));
      return error.userMessage;
    }
  }
}
