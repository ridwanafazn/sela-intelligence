import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/status_chip.dart';
import '../journal/journal_models.dart';
import '../journal/journal_revision.dart';
import '../journal/offline_journal_repository.dart';
import '../journal/widgets_home.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import 'search_models.dart';
import 'search_repository.dart';

/// Entries first, filtered by words, status, and date; then whatever else
/// matches among memories, insights, and analyses.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final Set<String> _types = {'journals', 'memories', 'insights', 'analyses'};
  Timer? _debounce;

  String? _status;
  DateTimeRange? _range;

  final List<JournalEntry> _entries = [];
  String? _cursor;
  bool _hasMore = false;
  bool _loading = true;
  String? _error;

  List<SearchResult> _others = const [];
  String? _othersError;
  ThemeOverview? _overview;

  /// Answers to older requests are dropped.
  int _run = 0;

  String get _query => _controller.text.trim();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _search();
      _loadThemes();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadThemes() async {
    ThemeOverview? overview;
    try {
      overview = await ref.read(themeRepositoryProvider).overview();
    } catch (_) {}
    if (mounted) setState(() => _overview = overview);
  }

  void _onChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _search);
  }

  Future<void> _search() async {
    final run = ++_run;
    setState(() {
      _loading = true;
      _error = null;
      _othersError = null;
    });
    await Future.wait([_searchEntries(run), _searchOthers(run)]);
    if (mounted && run == _run) setState(() => _loading = false);
  }

  Future<JournalPage> _page(String? cursor) {
    String? day(DateTime? value) =>
        value == null ? null : DateFormat('yyyy-MM-dd').format(value);
    return ref
        .read(journalRepositoryProvider)
        .list(
          cursor: cursor,
          query: _query,
          status: _status,
          from: day(_range?.start),
          to: day(_range?.end),
        );
  }

  Future<void> _searchEntries(int run) async {
    try {
      final page = await _page(null);
      if (!mounted || run != _run) return;
      setState(() {
        _entries
          ..clear()
          ..addAll(page.items);
        _cursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } on ApiException catch (error) {
      if (mounted && run == _run) setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted && run == _run) {
        setState(() => _error = 'Tidak bisa mencari.');
      }
    }
  }

  /// Needs two characters; the server searches by meaning here too.
  Future<void> _searchOthers(int run) async {
    final query = _query;
    if (query.length < 2 || _types.isEmpty) {
      setState(() => _others = const []);
      return;
    }
    try {
      final response = await ref
          .read(searchRepositoryProvider)
          .search(query: query, types: _types.toList());
      if (mounted && run == _run) setState(() => _others = response.results);
    } catch (error) {
      if (!mounted || run != _run) return;
      setState(() {
        _others = const [];
        _othersError = error is ApiException
            ? error.userMessage
            : 'Tidak bisa mencari memory dan insight.';
      });
    }
  }

  Future<void> _more() async {
    final run = _run;
    setState(() => _loading = true);
    try {
      final page = await _page(_cursor);
      if (!mounted || run != _run) return;
      setState(() {
        _entries.addAll(page.items);
        _cursor = page.nextCursor;
        _hasMore = page.hasMore;
      });
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted && run == _run) setState(() => _loading = false);
    }
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
      initialDateRange: _range,
      helpText: 'Pilih rentang tanggal',
      saveText: 'Terapkan',
    );
    if (range == null || !mounted) return;
    setState(() => _range = range);
    await _search();
  }

  Future<void> _open(String location) async {
    await context.push(location);
  }

  Future<void> _openResult(SearchResult result) async {
    switch (result.type) {
      case 'journal':
        await _open('/journal/${result.id}');
      case 'memory':
        await _open('/memories/${result.id}');
      case 'insight':
        await _open('/insights/${result.id}');
      case 'analysis':
        final journalId = result.parentId;
        if (journalId != null) {
          await _open('/journal/$journalId/analysis');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(journalRevisionProvider, (_, _) {
      _search();
      _loadThemes();
    });
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(onBack: () => context.pop(), center: const Text('Cari')),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: (_) {
                  _debounce?.cancel();
                  _search();
                },
                decoration: InputDecoration(
                  hintText: 'Cari tulisan, memory, insight...',
                  prefixIcon: const Icon(
                    AppIcons.search,
                    color: AppColors.muted,
                  ),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            _controller.clear();
                            _onChanged('');
                          },
                          icon: const Icon(AppIcons.close, size: 18),
                        ),
                ),
              ),
            ),
            Expanded(child: _results(context)),
          ],
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final themes = _overview?.themes ?? const <ThemeSummary>[];
    final names = _overview?.supported == true
        ? _overview!.namesByJournal
        : null;
    final shownIds = {for (final entry in _entries) entry.id};
    // Journals found only by the wider search are not repeated, and are left
    // out while a status or date filter is on, which it does not apply.
    final others = [
      for (final result in _others)
        if (result.type != 'journal' ||
            (!shownIds.contains(result.id) &&
                _status == null &&
                _range == null))
          result,
    ];
    final range = _range;
    String day(DateTime value) => DateFormat('d MMM', 'id_ID').format(value);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (label, value) in const [
              ('Semua', null),
              ('Terbit', 'active'),
              ('Draf', 'draft'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _status == value,
                showCheckmark: false,
                onSelected: (_) {
                  setState(() => _status = value);
                  _search();
                },
              ),
            InputChip(
              label: Text(
                range == null
                    ? 'Rentang tanggal'
                    : '${day(range.start)} – ${day(range.end)}',
              ),
              onPressed: _pickRange,
              onDeleted: range == null
                  ? null
                  : () {
                      setState(() => _range = null);
                      _search();
                    },
              deleteButtonTooltipMessage: 'Hapus filter tanggal',
            ),
          ],
        ),
        if (themes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Tema', style: text.titleMedium),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < themes.length && i < 8; i++)
                ActionChip(
                  label: Text(themes[i].name),
                  onPressed: () => _open('/themes/${themes[i].id}?color=$i'),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        const OfflineNotice(
          feature: 'Pencarian',
          message: 'Hasil dari tulisan yang tersimpan di perangkat mungkin belum terbaru.',
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (_error != null)
          EmptyState(
            icon: AppIcons.cloudOff,
            title: 'Pencarian gagal',
            message: _error!,
            action: OutlinedButton(
              onPressed: _search,
              child: const Text('Coba lagi'),
            ),
          )
        else if (_entries.isEmpty && others.isEmpty && !_loading)
          const EmptyState(
            icon: AppIcons.searchOff,
            title: 'Tidak ada yang cocok',
            message: 'Ubah kata kunci atau filter.',
          )
        else if (_entries.isNotEmpty) ...[
          Text(
            '${_entries.length}${_hasMore ? '+' : ''} tulisan',
            style: text.labelSmall,
          ),
          const SizedBox(height: 8),
          for (final entry in _entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: EntryCard(
                entry: entry,
                highlight: _query,
                themes: names?[entry.id],
                onTap: () => _open('/journal/${entry.id}'),
              ),
            ),
          if (_hasMore)
            Center(
              child: TextButton(
                onPressed: _loading ? null : _more,
                child: const Text('Muat lebih banyak'),
              ),
            ),
        ],
        if (_query.length >= 2) ...[
          const SizedBox(height: 10),
          Text('Selain tulisanmu', style: text.titleMedium),
          Wrap(
            spacing: 8,
            children: [
              for (final (type, label) in const [
                ('memories', 'Memory'),
                ('insights', 'Insight'),
                ('analyses', 'Analisis'),
              ])
                FilterChip(
                  label: Text(label),
                  selected: _types.contains(type),
                  onSelected: (selected) {
                    setState(
                      () => selected ? _types.add(type) : _types.remove(type),
                    );
                    _search();
                  },
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (_othersError != null)
            Text(_othersError!, style: text.bodySmall)
          else if (others.isEmpty && !_loading)
            Text('Tidak ada hasil lain.', style: text.bodySmall),
          for (final result in others)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SearchResultCard(
                result: result,
                onTap: () => _openResult(result),
              ),
            ),
        ],
      ],
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  const _SearchResultCard({required this.result, required this.onTap});

  final SearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final typeLabel = switch (result.type) {
      'journal' => 'Jurnal',
      'memory' => 'Memory',
      'insight' => 'Insight',
      'analysis' => 'Analisis',
      _ => 'Lainnya',
    };
    final date = DateTime.tryParse(result.date);
    return SoftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(
                label: typeLabel,
                color: AppColors.primary,
                background: AppColors.primaryContainer,
              ),
              if (result.sensitivity == 'sensitive') ...[
                const SizedBox(width: 6),
                const StatusChip(
                  label: 'Sensitif',
                  color: AppColors.warning,
                  background: AppColors.accentSoft,
                  icon: AppIcons.lock,
                ),
              ],
              const Spacer(),
              if (result.date.isNotEmpty)
                Text(
                  date == null
                      ? result.date
                      : DateFormat('d MMM yyyy', 'id_ID').format(date),
                  style: theme.textTheme.labelSmall,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(result.displayTitle, style: theme.textTheme.titleMedium),
          if (result.snippet.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              result.snippet,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
