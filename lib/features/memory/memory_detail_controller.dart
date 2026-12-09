import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'memory_models.dart';
import 'memory_repository.dart';

/// One memory as its detail screen shows it. [working] is true while a
/// feedback or a delete is on its way, so the buttons wait.
class MemoryDetailState {
  const MemoryDetailState({
    this.memory,
    this.error,
    this.working = false,
    this.changed = false,
  });

  final MemoryDetail? memory;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;
  final bool working;

  /// True once this memory changed here, so the list reloads on return.
  final bool changed;

  MemoryDetailState copyWith({
    MemoryDetail? memory,
    bool? working,
    bool? changed,
  }) {
    return MemoryDetailState(
      memory: memory ?? this.memory,
      error: error,
      working: working ?? this.working,
      changed: changed ?? this.changed,
    );
  }
}

/// Dropped with the screen, per memory id, so one person's memory is never kept
/// for the next person to sign in on this phone.
final memoryDetailProvider = AsyncNotifierProvider.autoDispose
    .family<MemoryDetailController, MemoryDetailState, String>(
      MemoryDetailController.new,
    );

class MemoryDetailController extends AsyncNotifier<MemoryDetailState> {
  MemoryDetailController(this.id);

  /// The id the screen was opened with.
  final String id;

  MemoryRepository get _repo => ref.read(memoryRepositoryProvider);

  @override
  Future<MemoryDetailState> build() async {
    try {
      return MemoryDetailState(memory: await _repo.get(id));
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return MemoryDetailState(error: error.userMessage);
    } catch (_) {
      return const MemoryDetailState(error: 'Tidak bisa memuat memory.');
    }
  }

  MemoryDetailState get _current => state.requireValue;

  /// The record on screen. A correction replaces the memory with a new one, so
  /// later actions must use its id, not the id the screen was opened with.
  String get _currentId {
    final current = _current.memory?.id;
    return current == null || current.isEmpty ? id : current;
  }

  /// The retry after a failed read.
  void reload() => ref.invalidateSelf();

  /// Saves the person's answer. Returns the message to show: what was saved,
  /// or why it was not.
  Future<String> feedback(String action, {String? correctedContent}) async {
    state = AsyncData(_current.copyWith(working: true));
    try {
      final updated = await _repo.feedback(
        id: _currentId,
        action: action,
        correctedContent: correctedContent,
      );
      if (ref.mounted) {
        state = AsyncData(
          _current.copyWith(memory: updated, working: false, changed: true),
        );
      }
      return switch (action) {
        'correct' => 'Memory dikoreksi.',
        'reject' => 'Memory ditolak.',
        _ => 'Memory dikonfirmasi.',
      };
    } on ApiException catch (error) {
      if (ref.mounted) state = AsyncData(_current.copyWith(working: false));
      return error.userMessage;
    }
  }

  /// Deletes the memory. Null when it is gone; otherwise why it is not.
  Future<String?> delete() async {
    state = AsyncData(_current.copyWith(working: true));
    try {
      await _repo.delete(_currentId);
      return null;
    } on ApiException catch (error) {
      if (ref.mounted) state = AsyncData(_current.copyWith(working: false));
      return error.userMessage;
    }
  }
}
