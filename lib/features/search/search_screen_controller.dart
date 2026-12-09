import 'dart:async';

import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_exception.dart';
import '../journal/journal_models.dart';
import '../journal/journal_revision.dart';
import '../journal/offline_journal_repository.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import 'search_models.dart';
import 'search_repository.dart';

/// The search screen: the entries that match the words and filters, then what
/// else matches among memories, insights and analyses. The text field and its
/// delay stay with the screen.
class SearchState {
  const SearchState({
    this.query = '',
    this.status,
    this.range,
    this.types = const {'journals', 'memories', 'insights', 'analyses'},
    this.entries = const [],
    this.cursor,
    this.hasMore = false,
    this.loading = true,
    this.error,
    this.others = const [],
    this.othersError,
    this.overview,
  });

  /// The words of the last search, trimmed.
  final String query;

  /// `active`, `draft`, or null for both.
  final String? status;
  final DateTimeRange? range;
  final Set<String> types;

  final List<JournalEntry> entries;
  final String? cursor;
  final bool hasMore;
  final bool loading;
  final String? error;

  final List<SearchResult> others;
  final String? othersError;
  final ThemeOverview? overview;

  SearchState copyWith({
    String? query,
    String? status,
    bool clearStatus = false,
    DateTimeRange? range,
    bool clearRange = false,
    Set<String>? types,
    List<JournalEntry>? entries,
    String? cursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? loading,
    String? error,
    bool clearError = false,
    List<SearchResult>? others,
    String? othersError,
    bool clearOthersError = false,
    ThemeOverview? overview,
  }) {
    return SearchState(
      query: query ?? this.query,
      status: clearStatus ? null : (status ?? this.status),
      range: clearRange ? null : (range ?? this.range),
      types: types ?? this.types,
      entries: entries ?? this.entries,
      cursor: clearCursor ? null : (cursor ?? this.cursor),
      hasMore: hasMore ?? this.hasMore,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      others: others ?? this.others,
      othersError: clearOthersError ? null : (othersError ?? this.othersError),
      overview: overview ?? this.overview,
    );
  }
}

/// Dropped with the screen, so the next person to sign in on this phone never
/// sees what the last one searched for.
final searchProvider =
    NotifierProvider.autoDispose<SearchScreenController, SearchState>(
      SearchScreenController.new,
    );

class SearchScreenController extends Notifier<SearchState> {
  /// Answers to older requests are dropped.
  int _run = 0;

  @override
  SearchState build() {
    // An entry or a theme changed somewhere else.
    ref.listen(journalRevisionProvider, (_, _) {
      unawaited(search());
      unawaited(loadThemes());
    });
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      unawaited(search());
      unawaited(loadThemes());
    });
    return const SearchState();
  }

  Future<void> loadThemes() async {
    ThemeOverview? overview;
    try {
      overview = await ref.read(themeRepositoryProvider).overview();
    } catch (_) {}
    if (ref.mounted) state = state.copyWith(overview: overview);
  }

  /// Searches again. [query] is new words; without it the last ones are used.
  Future<void> search({String? query}) async {
    if (query != null) state = state.copyWith(query: query.trim());
    final run = ++_run;
    state = state.copyWith(
      loading: true,
      clearError: true,
      clearOthersError: true,
    );
    await Future.wait([_searchEntries(run), _searchOthers(run)]);
    if (ref.mounted && run == _run) state = state.copyWith(loading: false);
  }

  Future<void> setStatus(String? status) {
    state = status == null
        ? state.copyWith(clearStatus: true)
        : state.copyWith(status: status);
    return search();
  }

  Future<void> setRange(DateTimeRange? range) {
    state = range == null
        ? state.copyWith(clearRange: true)
        : state.copyWith(range: range);
    return search();
  }

  Future<void> setType(String type, {required bool selected}) {
    final types = {...state.types};
    selected ? types.add(type) : types.remove(type);
    state = state.copyWith(types: types);
    return search();
  }

  Future<JournalPage> _page(String? cursor) {
    String? day(DateTime? value) =>
        value == null ? null : DateFormat('yyyy-MM-dd').format(value);
    final now = state;
    return ref
        .read(journalRepositoryProvider)
        .list(
          cursor: cursor,
          query: now.query,
          status: now.status,
          from: day(now.range?.start),
          to: day(now.range?.end),
        );
  }

  Future<void> _searchEntries(int run) async {
    try {
      final page = await _page(null);
      if (!ref.mounted || run != _run) return;
      state = state.copyWith(
        entries: page.items,
        cursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
      );
    } on ApiException catch (error) {
      if (ref.mounted && run == _run) {
        state = state.copyWith(error: error.userMessage);
      }
    } catch (_) {
      if (ref.mounted && run == _run) {
        state = state.copyWith(error: 'Tidak bisa mencari.');
      }
    }
  }

  /// Needs two characters; the server searches by meaning here too.
  Future<void> _searchOthers(int run) async {
    final query = state.query;
    final types = state.types;
    if (query.length < 2 || types.isEmpty) {
      state = state.copyWith(others: const []);
      return;
    }
    try {
      final response = await ref
          .read(searchRepositoryProvider)
          .search(query: query, types: types.toList());
      if (ref.mounted && run == _run) {
        state = state.copyWith(others: response.results);
      }
    } catch (error) {
      if (!ref.mounted || run != _run) return;
      state = state.copyWith(
        others: const [],
        othersError: error is ApiException
            ? error.userMessage
            : 'Tidak bisa mencari memory dan insight.',
      );
    }
  }

  /// The next page of entries. Returns why it failed, for a message.
  Future<String?> loadMore() async {
    final run = _run;
    state = state.copyWith(loading: true);
    try {
      final page = await _page(state.cursor);
      if (!ref.mounted || run != _run) return null;
      state = state.copyWith(
        entries: [...state.entries, ...page.items],
        cursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
      );
      return null;
    } on ApiException catch (error) {
      return error.userMessage;
    } finally {
      if (ref.mounted && run == _run) state = state.copyWith(loading: false);
    }
  }
}
