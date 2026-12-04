import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import 'search_models.dart';
import 'search_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final Set<String> _types = {'journals', 'memories', 'insights', 'analyses'};
  Timer? _debounce;
  SearchResponse? _response;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _response = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _search());
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.length < 2 || _loading) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ref
          .read(searchRepositoryProvider)
          .search(query: query, types: _types.toList());
      if (!mounted) {
        return;
      }
      setState(() => _response = response);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa mencari.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openResult(SearchResult result) async {
    switch (result.type) {
      case 'journal':
        await context.push('/journal/${result.id}');
      case 'memory':
        await context.push('/memories/${result.id}');
      case 'insight':
        await context.push('/insights/${result.id}');
      case 'analysis':
        final journalId = result.parentId;
        if (journalId != null) {
          await context.push('/journal/$journalId/analysis');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final response = _response;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                      icon: AppIcons.arrowBack,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.search,
                        onChanged: _onChanged,
                        onSubmitted: (_) => _search(),
                        decoration: InputDecoration(
                          hintText: 'Cari jurnal, memory, insight...',
                          filled: true,
                          fillColor: AppColors.surface,
                          prefixIcon: const Icon(
                            AppIcons.search,
                            color: AppColors.muted,
                          ),
                          suffixIcon: _controller.text.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _controller.clear();
                                    _onChanged('');
                                  },
                                  icon: const Icon(AppIcons.close, size: 18),
                                ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final option in const [
                      ('journals', 'Jurnal'),
                      ('memories', 'Memory'),
                      ('insights', 'Insight'),
                      ('analyses', 'Analisis'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(option.$2),
                          selected: _types.contains(option.$1),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _types.add(option.$1);
                              } else {
                                _types.remove(option.$1);
                              }
                            });
                            if (_controller.text.trim().length >= 2) {
                              _search();
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: EmptyState(
                          icon: AppIcons.cloudOff,
                          title: 'Pencarian gagal',
                          message: _error!,
                          action: OutlinedButton(
                            onPressed: _search,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      )
                    : response == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Text(
                            'Ketik minimal dua karakter untuk mencari di seluruh ruang refleksimu.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                        ),
                      )
                    : response.results.isEmpty
                    ? EmptyState(
                        icon: AppIcons.searchOff,
                        title: 'Tidak ada hasil',
                        message:
                            'Tidak ditemukan hasil untuk "${response.query}". Coba kata lain atau ubah filter.',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
                        children: [
                          const OfflineNotice(
                            feature: 'Pencarian',
                            message: 'Hasil dari pencarian terakhir yang tersimpan mungkin belum terbaru.',
                          ),
                          Text(
                            '${response.results.length} hasil untuk "${response.query}"',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final result in response.results)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _SearchResultCard(
                                result: result,
                                onTap: () => _openResult(result),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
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
                  _formatDate(result.date),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(result.displayTitle, style: theme.textTheme.titleMedium),
          if (result.snippet.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              result.snippet,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatDate(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : DateFormat('d MMM yyyy', 'id_ID').format(date);
}
