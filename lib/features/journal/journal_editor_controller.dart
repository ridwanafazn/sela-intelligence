import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import 'journal_models.dart';
import 'offline_journal_repository.dart';

/// How a save ended, for the editor to act on.
sealed class EditorSaveResult {
  const EditorSaveResult();
}

class EditorSaved extends EditorSaveResult {
  const EditorSaved(this.entry);

  final JournalEntry entry;
}

class EditorSaveFailed extends EditorSaveResult {
  const EditorSaveFailed(this.message, {this.conflict = false});

  final String message;

  /// Someone changed the entry elsewhere, so it must be read again before
  /// anything is saved over it.
  final bool conflict;
}

/// The session ended, which the app handles.
class EditorSessionEnded extends EditorSaveResult {
  const EditorSessionEnded();
}

/// How reading an entry ended.
sealed class EditorLoadResult {
  const EditorLoadResult();
}

class EditorLoaded extends EditorLoadResult {
  const EditorLoaded(this.entry);

  final JournalEntry entry;
}

class EditorLoadFailed extends EditorLoadResult {
  const EditorLoadFailed(this.message);

  final String message;
}

class EditorLoadSessionEnded extends EditorLoadResult {
  const EditorLoadSessionEnded();
}

/// The editor's reads and writes, and the topics of the page it is on. The
/// text, the autosave timer and what the page says about saving stay in the
/// widget, which owns them. State is the topics of the saved page.
///
/// Dropped with the screen, so the next person to sign in on this phone never
/// sees the last person's topics.
final journalEditorProvider =
    NotifierProvider.autoDispose<JournalEditorController, List<ThemeRef>>(
      JournalEditorController.new,
    );

class JournalEditorController extends Notifier<List<ThemeRef>> {
  static const _uuid = Uuid();

  /// Kept until a create goes through, so a retry after a lost answer does not
  /// make the page twice.
  String? _idempotencyKey;

  @override
  List<ThemeRef> build() => const [];

  Future<EditorLoadResult> load(String id) async {
    try {
      return EditorLoaded(await ref.read(journalRepositoryProvider).get(id));
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return const EditorLoadSessionEnded();
      }
      return EditorLoadFailed(error.userMessage);
    } catch (_) {
      return const EditorLoadFailed('Tidak bisa memuat jurnal.');
    }
  }

  /// Creates the page when [entry] is null, otherwise saves over it.
  Future<EditorSaveResult> save({
    required JournalEntry? entry,
    required String title,
    required String content,
    required String status,
  }) async {
    final repository = ref.read(journalRepositoryProvider);
    try {
      if (entry == null) {
        _idempotencyKey ??= _uuid.v4();
        final created = await repository.create(
          title: title,
          content: content,
          status: status,
          idempotencyKey: _idempotencyKey,
        );
        _idempotencyKey = null;
        return EditorSaved(created);
      }
      return EditorSaved(
        await repository.update(
          id: entry.id,
          version: entry.version,
          title: title,
          content: content,
          status: status,
        ),
      );
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return const EditorSessionEnded();
      }
      if (error.isConflict || error.isPreconditionRequired) {
        return const EditorSaveFailed(
          'Jurnal ini sudah diubah di tempat lain. Muat ulang sebelum menyimpan.',
          conflict: true,
        );
      }
      return EditorSaveFailed(error.userMessage);
    } catch (_) {
      return const EditorSaveFailed(
        'Tidak bisa menyimpan jurnal. Periksa koneksi dan coba lagi.',
      );
    }
  }

  /// Topics are extra: a server without them leaves the page as it is.
  Future<void> loadTopics(JournalEntry entry) async {
    if (entry.pendingSync) return;
    try {
      final topics = await ref
          .read(themeRepositoryProvider)
          .forJournal(entry.remoteId ?? entry.id);
      if (ref.mounted) state = topics;
    } catch (_) {}
  }

  /// Puts a topic on the saved page. Null when it is on; otherwise the message.
  Future<String?> addTopic(JournalEntry entry, String name) async {
    try {
      await ref
          .read(themeRepositoryProvider)
          .add(entry.remoteId ?? entry.id, name);
      await loadTopics(entry);
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    }
  }
}
