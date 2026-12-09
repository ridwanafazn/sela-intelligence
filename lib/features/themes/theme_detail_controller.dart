import 'dart:async';

import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_exception.dart';
import '../insights/insight_repository.dart';
import '../insights/insight_wait.dart';
import '../journal/journal_revision.dart';
import '../journal/offline_journal_repository.dart';
import '../journal/widgets_home.dart';
import 'theme_models.dart';
import 'theme_repository.dart';
import 'theme_widgets.dart';

/// One theme as its detail screen shows it: the entries it appears in, and the
/// other days of the last weeks that have writing.
class ThemeDetailState {
  const ThemeDetailState({
    this.theme,
    this.writtenDays = const {},
    this.error,
    this.asking = false,
  });

  final ThemeDetail? theme;

  /// Other days with writing, shaded behind the theme's own days.
  final Set<DateTime> writtenDays;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;

  /// An insight about this theme is being made.
  final bool asking;

  ThemeDetailState copyWith({
    ThemeDetail? theme,
    Set<DateTime>? writtenDays,
    bool? asking,
    String? error,
    bool clearError = false,
  }) {
    return ThemeDetailState(
      theme: theme ?? this.theme,
      writtenDays: writtenDays ?? this.writtenDays,
      error: clearError ? null : (error ?? this.error),
      asking: asking ?? this.asking,
    );
  }
}

/// How asking for an insight about a theme ended, for the screen to act on.
sealed class ThemeAskResult {
  const ThemeAskResult();
}

/// An insight was made; the screen opens it.
class ThemeAskCreated extends ThemeAskResult {
  const ThemeAskCreated(this.insightId);

  final String insightId;
}

/// Nothing to open; [message] says why or what to do.
class ThemeAskMessage extends ThemeAskResult {
  const ThemeAskMessage(this.message);

  final String message;
}

/// Dropped with the screen, per theme id, so one person's theme is never kept
/// for the next person to sign in on this phone.
final themeDetailProvider = AsyncNotifierProvider.autoDispose
    .family<ThemeDetailController, ThemeDetailState, String>(
      ThemeDetailController.new,
    );

class ThemeDetailController extends AsyncNotifier<ThemeDetailState> {
  ThemeDetailController(this.id);

  final String id;

  ThemeRepository get _themes => ref.read(themeRepositoryProvider);

  @override
  Future<ThemeDetailState> build() async {
    // The days with writing come in on their own, a moment later.
    unawaited(Future.microtask(_loadWrittenDays));
    try {
      return ThemeDetailState(theme: await _themes.get(id));
    } on ApiException catch (error) {
      return ThemeDetailState(error: error.userMessage);
    } catch (_) {
      return const ThemeDetailState(error: 'Tidak bisa memuat tema.');
    }
  }

  ThemeDetailState get _current => state.requireValue;

  /// Reads the theme again, keeping what is on screen while it runs.
  Future<void> reload() async {
    if (!state.hasValue) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(_current.copyWith(clearError: true));
    try {
      final theme = await _themes.get(id);
      if (ref.mounted) state = AsyncData(_current.copyWith(theme: theme));
    } on ApiException catch (error) {
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(error: error.userMessage));
      }
    } catch (_) {
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(error: 'Tidak bisa memuat tema.'));
      }
    }
  }

  Future<void> _loadWrittenDays() async {
    final window = ThemeWindow(DateTime.now());
    try {
      final page = await ref
          .read(journalRepositoryProvider)
          .list(
            from: DateFormat('yyyy-MM-dd').format(window.start),
            to: DateFormat('yyyy-MM-dd').format(window.today),
            limit: 100,
          );
      if (ref.mounted && state.hasValue) {
        state = AsyncData(
          _current.copyWith(
            writtenDays: {for (final e in page.items) entryDay(e)},
          ),
        );
      }
    } catch (_) {}
  }

  void _changed() => ref.read(journalRevisionProvider.notifier).bump();

  /// Gives the theme a new name. Null when done; otherwise the message to show.
  Future<String?> rename(String name) async {
    try {
      await _themes.rename(id, name);
      _changed();
      await reload();
      return null;
    } on ApiException catch (error) {
      return error.isConflict
          ? 'Nama itu sudah dipakai. Pakai Gabungkan untuk menyatukannya.'
          : error.userMessage;
    }
  }

  /// The other themes this one could be merged into, or why they could not be
  /// read.
  Future<({List<ThemeSummary> others, String? error})> mergeTargets() async {
    try {
      final overview = await _themes.overview();
      return (
        others: overview.themes
            .where((other) => other.id != id)
            .toList(growable: false),
        error: null,
      );
    } on ApiException catch (error) {
      return (others: const <ThemeSummary>[], error: error.userMessage);
    }
  }

  /// Moves the writing to [targetId]. Null when done; otherwise the message.
  Future<String?> merge(String targetId) async {
    try {
      await _themes.merge(id, targetId);
      _changed();
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    }
  }

  /// Removes the theme from every entry. Null when done; otherwise the message.
  Future<String?> delete() async {
    try {
      await _themes.delete(id);
      _changed();
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    }
  }

  /// An insight about this theme, over the time it has been written about.
  Future<ThemeAskResult> ask() async {
    final theme = state.value?.theme;
    if (theme == null || theme.entries.isEmpty || _current.asking) {
      return const ThemeAskMessage('');
    }
    final today = ThemeWindow(DateTime.now()).today;
    final dates = theme.entries.map((entry) => entry.date).toList()..sort();
    final yearAgo = DateUtils.addDaysToDate(today, -365);
    final start = dates.first.isBefore(yearAgo) ? yearAgo : dates.first;
    state = AsyncData(_current.copyWith(asking: true));
    try {
      final repository = ref.read(insightRepositoryProvider);
      final accepted = await repository.request(
        period: 'custom',
        startDate: DateFormat('yyyy-MM-dd').format(start),
        endDate: DateFormat('yyyy-MM-dd').format(today),
        focus: 'Mengapa tema "${theme.name}" terus kembali di tulisanku?',
      );
      final job = await finishInsightJob(
        repository,
        accepted.jobId,
        stop: () => !ref.mounted,
      );
      if (job == null) {
        return const ThemeAskMessage(
          'Insight masih diproses. Lihat di Pola sebentar lagi.',
        );
      }
      if (job.insightId != null && job.outcome == 'insight_created') {
        return ThemeAskCreated(job.insightId!);
      }
      return ThemeAskMessage(insightOutcomeMessage(job));
    } on ApiException catch (error) {
      return ThemeAskMessage(error.userMessage);
    } finally {
      if (ref.mounted) state = AsyncData(_current.copyWith(asking: false));
    }
  }
}
