import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import 'journal_models.dart';
import 'journal_revision.dart';
import 'offline_journal_repository.dart';

/// One entry as its detail screen shows it, with the themes it carries.
class JournalDetailState {
  const JournalDetailState({
    this.entry,
    this.themes,
    this.tagging = false,
    this.error,
  });

  final JournalEntry? entry;

  /// Null where themes are not available, or the entry is not on the server
  /// yet, which hides the section.
  final List<ThemeRef>? themes;

  /// A theme is being added or removed, so the buttons wait.
  final bool tagging;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;

  JournalDetailState copyWith({
    JournalEntry? entry,
    List<ThemeRef>? themes,
    bool clearThemes = false,
    bool? tagging,
    String? error,
    bool clearError = false,
  }) {
    return JournalDetailState(
      entry: entry ?? this.entry,
      themes: clearThemes ? null : (themes ?? this.themes),
      tagging: tagging ?? this.tagging,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Dropped with the screen, per entry id, so one person's entry is never kept
/// for the next person to sign in on this phone.
final journalDetailProvider = AsyncNotifierProvider.autoDispose
    .family<JournalDetailController, JournalDetailState, String>(
      JournalDetailController.new,
    );

class JournalDetailController extends AsyncNotifier<JournalDetailState> {
  JournalDetailController(this.id);

  final String id;

  @override
  Future<JournalDetailState> build() async {
    try {
      final entry = await ref.read(journalRepositoryProvider).get(id);
      unawaited(Future.microtask(_loadThemes));
      return JournalDetailState(entry: entry);
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return JournalDetailState(error: error.userMessage);
    } catch (_) {
      return const JournalDetailState(error: 'Tidak bisa memuat jurnal.');
    }
  }

  JournalDetailState get _current => state.requireValue;

  /// The id the server knows the entry by.
  String get _journalId => _current.entry!.remoteId ?? _current.entry!.id;

  /// Reads the entry again, keeping what is on screen while it runs. The
  /// editor may have written even when it reports nothing.
  Future<void> reload() async {
    if (!state.hasValue || _current.entry == null) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(_current.copyWith(clearError: true));
    try {
      final entry = await ref.read(journalRepositoryProvider).get(id);
      if (!ref.mounted) return;
      state = AsyncData(_current.copyWith(entry: entry));
      unawaited(_loadThemes());
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } catch (_) {
      if (ref.mounted) {
        state = AsyncData(
          _current.copyWith(error: 'Tidak bisa memuat jurnal.'),
        );
      }
    }
  }

  Future<void> _loadThemes() async {
    if (!ref.mounted || !state.hasValue) return;
    final entry = _current.entry;
    if (entry == null || entry.pendingSync || entry.conflict) {
      state = AsyncData(_current.copyWith(clearThemes: true));
      return;
    }
    try {
      final themes = await ref
          .read(themeRepositoryProvider)
          .forJournal(_journalId);
      if (ref.mounted) state = AsyncData(_current.copyWith(themes: themes));
    } catch (_) {
      if (ref.mounted) state = AsyncData(_current.copyWith(clearThemes: true));
    }
  }

  /// Runs one theme change, then reads the entry's themes again. Null when
  /// done; otherwise the message to show.
  Future<String?> _tag(
    Future<void> Function(ThemeRepository themes) change,
  ) async {
    if (!state.hasValue || _current.tagging) return null;
    state = AsyncData(_current.copyWith(tagging: true));
    try {
      await change(ref.read(themeRepositoryProvider));
      if (!ref.mounted) return null;
      ref.read(journalRevisionProvider.notifier).bump();
      await _loadThemes();
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    } finally {
      if (ref.mounted && state.hasValue) {
        state = AsyncData(_current.copyWith(tagging: false));
      }
    }
  }

  /// Takes a theme off this entry. Null when done; otherwise the message.
  Future<String?> detach(ThemeRef theme) {
    final journalId = _journalId;
    return _tag((themes) => themes.remove(journalId, theme.id));
  }

  /// Puts a theme on this entry, by name. Null when done; otherwise the
  /// message.
  Future<String?> attach(String name) {
    final journalId = _journalId;
    return _tag((themes) => themes.add(journalId, name));
  }

  /// Names of the themes this entry does not carry yet, to suggest.
  Future<List<String>> themeSuggestions() async {
    try {
      final overview = await ref.read(themeRepositoryProvider).overview();
      final attached = {
        for (final theme in state.value?.themes ?? const <ThemeRef>[]) theme.id,
      };
      return [
        for (final theme in overview.themes)
          if (!attached.contains(theme.id)) theme.name,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Deletes the entry. [deleted] says it is gone. Without it, [message] is
  /// what to show, or null when the session ended, which the app handles.
  Future<({bool deleted, String? message})> delete() async {
    final entry = state.value?.entry;
    if (entry == null) return (deleted: false, message: null);
    try {
      await ref
          .read(journalRepositoryProvider)
          .delete(id: entry.id, version: entry.version);
      if (ref.mounted) ref.read(journalRevisionProvider.notifier).bump();
      return (deleted: true, message: null);
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return (deleted: false, message: null);
      }
      return (deleted: false, message: error.userMessage);
    }
  }
}
