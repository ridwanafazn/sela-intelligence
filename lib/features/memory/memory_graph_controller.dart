import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'memory_models.dart';
import 'memory_repository.dart';

/// The memories the graph draws, and the detail of each one for its links.
class MemoryGraphState {
  const MemoryGraphState({
    this.items = const [],
    this.details = const {},
    this.error,
  });

  final List<MemoryItem> items;
  final Map<String, MemoryDetail> details;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;
}

/// Dropped with the screen, so the next person to sign in on this phone never
/// sees the last person's memories.
final memoryGraphProvider =
    AsyncNotifierProvider.autoDispose<MemoryGraphController, MemoryGraphState>(
      MemoryGraphController.new,
    );

class MemoryGraphController extends AsyncNotifier<MemoryGraphState> {
  @override
  Future<MemoryGraphState> build() async {
    try {
      final repository = ref.read(memoryRepositoryProvider);
      final page = await repository.list(status: 'all', limit: 30);
      final details = <String, MemoryDetail>{};
      await Future.wait(
        page.items.map((item) async {
          try {
            details[item.id] = await repository.get(item.id);
          } catch (_) {
            // A single detail failure must not hide the graph.
          }
        }),
      );
      return MemoryGraphState(items: page.items, details: details);
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return MemoryGraphState(error: error.userMessage);
    } catch (_) {
      return const MemoryGraphState(error: 'Tidak bisa memuat grafik memory.');
    }
  }

  /// The refresh button and the retry after a failed read.
  void reload() => ref.invalidateSelf();
}
