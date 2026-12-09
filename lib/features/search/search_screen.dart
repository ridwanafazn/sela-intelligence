import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/status_chip.dart';
import '../journal/widgets_home.dart';
import '../themes/theme_models.dart';
import 'search_models.dart';
import 'search_screen_controller.dart';

/// Entries first, filtered by words, status, and date; then whatever else
/// matches among memories, insights, and analyses.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;

  SearchScreenController get _search => ref.read(searchProvider.notifier);

  String get _query => _controller.text.trim();

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _search.search(query: _query),
    );
  }

  Future<void> _more() async {
    final message = await _search.loadMore();
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
      initialDateRange: ref.read(searchProvider).range,
      helpText: 'Pilih rentang tanggal',
      saveText: 'Terapkan',
    );
    if (range == null || !mounted) return;
    await _search.setRange(range);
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
                  _search.search(query: _query);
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
    final state = ref.watch(searchProvider);
    final overview = state.overview;
    final themes = overview?.themes ?? const <ThemeSummary>[];
    final names = overview?.supported == true ? overview!.namesByJournal : null;
    final entries = state.entries;
    final shownIds = {for (final entry in entries) entry.id};
    // Journals found only by the wider search are not repeated, and are left
    // out while a status or date filter is on, which it does not apply.
    final others = [
      for (final result in state.others)
        if (result.type != 'journal' ||
            (!shownIds.contains(result.id) &&
                state.status == null &&
                state.range == null))
          result,
    ];
    final range = state.range;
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
                selected: state.status == value,
                showCheckmark: false,
                onSelected: (_) => _search.setStatus(value),
              ),
            InputChip(
              label: Text(
                range == null
                    ? 'Rentang tanggal'
                    : '${day(range.start)} – ${day(range.end)}',
              ),
              onPressed: _pickRange,
              onDeleted: range == null ? null : () => _search.setRange(null),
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
        if (state.loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (state.error != null)
          EmptyState(
            icon: AppIcons.cloudOff,
            title: 'Pencarian gagal',
            message: state.error!,
            action: OutlinedButton(
              onPressed: _search.search,
              child: const Text('Coba lagi'),
            ),
          )
        else if (entries.isEmpty && others.isEmpty && !state.loading)
          const EmptyState(
            icon: AppIcons.searchOff,
            title: 'Tidak ada yang cocok',
            message: 'Ubah kata kunci atau filter.',
          )
        else if (entries.isNotEmpty) ...[
          Text(
            '${entries.length}${state.hasMore ? '+' : ''} tulisan',
            style: text.labelSmall,
          ),
          const SizedBox(height: 8),
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: EntryCard(
                entry: entry,
                highlight: _query,
                themes: names?[entry.id],
                onTap: () => _open('/journal/${entry.id}'),
              ),
            ),
          if (state.hasMore)
            Center(
              child: TextButton(
                onPressed: state.loading ? null : _more,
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
                  selected: state.types.contains(type),
                  onSelected: (selected) =>
                      _search.setType(type, selected: selected),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (state.othersError != null)
            Text(state.othersError!, style: text.bodySmall)
          else if (others.isEmpty && !state.loading)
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
