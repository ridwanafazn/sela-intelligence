import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../insights/insight_models.dart';
import '../insights/insight_repository.dart';
import 'timeline_models.dart';
import 'timeline_repository.dart';

final timelineProvider =
    AsyncNotifierProvider<TimelineController, List<LifeMoment>>(
      TimelineController.new,
    );

/// The newest weekly insight, if it still describes the present. The line is
/// fine without it, so a failure only leaves it out.
final weeklyConclusionProvider = FutureProvider.autoDispose<InsightListItem?>((
  ref,
) async {
  final userId = ref.watch(
    authControllerProvider.select((auth) => auth.me?.user.id),
  );
  if (userId == null) return null;
  try {
    final page = await ref
        .read(insightRepositoryProvider)
        .list(period: 'weekly', limit: 1);
    final latest = page.items.firstOrNull;
    if (latest == null) return null;
    final age = DateTime.now().difference(latest.createdAt);
    return age > const Duration(days: 14) ? null : latest;
  } catch (_) {
    return null;
  }
});

/// Owns the life line. Every change returns null, or what to tell the user.
class TimelineController extends AsyncNotifier<List<LifeMoment>> {
  @override
  Future<List<LifeMoment>> build() async {
    // A different person signing in starts from nothing.
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.me?.user.id),
    );
    if (userId == null) return const [];
    return _repo.list();
  }

  TimelineRepository get _repo => ref.read(timelineRepositoryProvider);

  /// Adds a moment, or replaces the one with [id].
  Future<String?> save(MomentDraft draft, {String? id}) =>
      _change(() => id == null ? _repo.create(draft) : _repo.update(id, draft));

  Future<String?> remove(String id) => _change(() => _repo.delete(id));

  Future<String?> _change(Future<void> Function() change) async {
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

/// What the line is filled from. The line works without it, so a failure only
/// leaves it out.
final fillProvider =
    AsyncNotifierProvider.autoDispose<FillController, FillOverview?>(
      FillController.new,
    );

class FillController extends AsyncNotifier<FillOverview?> {
  @override
  Future<FillOverview?> build() async {
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.me?.user.id),
    );
    if (userId == null) return null;
    try {
      final stored = await _repo.sources();
      // The line shows at once; asking the model can take a while.
      unawaited(Future.microtask(_fill));
      return stored;
    } on ApiException {
      return null;
    }
  }

  TimelineRepository get _repo => ref.read(timelineRepositoryProvider);

  Future<void> _fill() async {
    if (!ref.mounted) return;
    try {
      final filled = await _repo.fill();
      if (!ref.mounted) return;
      state = AsyncData(filled);
      if ((filled?.added ?? 0) > 0) ref.invalidate(timelineProvider);
    } on ApiException {
      // Next time the screen opens.
    }
  }

  Future<String?> setSources({
    required bool journals,
    required bool chats,
    required bool habits,
  }) async {
    try {
      await _repo.setSources(journals: journals, chats: chats, habits: habits);
      final overview = await _repo.sources();
      if (ref.mounted) state = AsyncData(overview);
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    }
  }
}
