import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'journal_models.dart';
import 'offline_journal_repository.dart';

class JournalCalendarScreen extends ConsumerStatefulWidget {
  const JournalCalendarScreen({super.key, this.initialMonth});

  /// Optional anchor for tests and deep links. Defaults to the current month.
  final DateTime? initialMonth;

  @override
  ConsumerState<JournalCalendarScreen> createState() =>
      _JournalCalendarScreenState();
}

class _JournalCalendarScreenState extends ConsumerState<JournalCalendarScreen> {
  late DateTime _month;
  DateTime? _selectedDay;
  List<JournalEntry> _entries = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final anchor = widget.initialMonth ?? DateTime.now();
    _month = DateTime(anchor.year, anchor.month);
    _selectedDay = DateTime(anchor.year, anchor.month, anchor.day);
    Future.microtask(_load);
  }

  String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _entryDate(JournalEntry entry) {
    return entry.entryDate.split('T').first;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final first = DateTime(_month.year, _month.month, 1);
    final last = DateTime(_month.year, _month.month + 1, 0);
    try {
      final page = await ref
          .read(journalRepositoryProvider)
          .list(from: _dateKey(first), to: _dateKey(last), limit: 100);
      if (!mounted) {
        return;
      }
      setState(() {
        _entries = page.items;
        final now = DateTime.now();
        final todayInMonth =
            now.year == _month.year && now.month == _month.month;
        final selected = _selectedDay;
        final selectedInMonth =
            selected != null &&
            selected.month == _month.month &&
            selected.year == _month.year;
        final selectedHasEntries =
            selected != null &&
            _entries.any((entry) => _entryDate(entry) == _dateKey(selected));
        if (!selectedInMonth) {
          _selectedDay =
              _firstDayWithEntries() ??
              (todayInMonth ? now : DateTime(_month.year, _month.month, 1));
        } else if (!selectedHasEntries && selected.day == now.day) {
          _selectedDay = _firstDayWithEntries() ?? selected;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).logout();
        return;
      }
      setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa memuat kalender jurnal.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  DateTime? _firstDayWithEntries() {
    if (_entries.isEmpty) {
      return null;
    }
    final dates =
        _entries
            .map((entry) {
              return DateTime.tryParse(_entryDate(entry));
            })
            .whereType<DateTime>()
            .toList()
          ..sort();
    return dates.isEmpty ? null : dates.first;
  }

  List<JournalEntry> get _selectedEntries {
    final selected = _selectedDay;
    if (selected == null) {
      return const [];
    }
    final key = _dateKey(selected);
    return _entries.where((entry) => _entryDate(entry) == key).toList();
  }

  void _changeMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    setState(() {
      _month = DateTime(next.year, next.month);
      _selectedDay = null;
    });
    _load();
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _month = DateTime(now.year, now.month);
      _selectedDay = DateTime(now.year, now.month, now.day);
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                      icon: AppIcons.arrowBack,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Kalender',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: _goToday,
                      child: const Text('Hari ini'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: EmptyState(
                          icon: AppIcons.cloudOff,
                          title: 'Tidak bisa memuat kalender',
                          message: _error!,
                          action: OutlinedButton(
                            onPressed: _load,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                        children: [
                          _buildMonthHeader(theme),
                          const SizedBox(height: 14),
                          _buildCalendar(theme),
                          const SizedBox(height: 22),
                          _buildSelectedDay(theme),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthHeader(ThemeData theme) {
    final monthLabel = DateFormat('MMMM yyyy', 'id_ID').format(_month);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                monthLabel,
                style: theme.textTheme.headlineSmall?.copyWith(
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${_entries.length} jurnal bulan ini',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        SoftIconButton(
          icon: AppIcons.chevronLeft,
          tooltip: 'Bulan sebelumnya',
          onPressed: () => _changeMonth(-1),
        ),
        const SizedBox(width: 8),
        SoftIconButton(
          icon: AppIcons.chevronRight,
          tooltip: 'Bulan berikutnya',
          onPressed: () => _changeMonth(1),
        ),
      ],
    );
  }

  Widget _buildCalendar(ThemeData theme) {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = (first.weekday - 1) % 7;
    final cells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final today = DateTime.now();
    const weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      child: Column(
        children: [
          Row(
            children: [
              for (final day in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 48,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - leading + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date = DateTime(_month.year, _month.month, dayNumber);
              final key = _dateKey(date);
              final entries = _entries
                  .where((entry) => _entryDate(entry) == key)
                  .toList(growable: false);
              final selected =
                  _selectedDay != null && _dateKey(_selectedDay!) == key;
              final isToday =
                  today.year == date.year &&
                  today.month == date.month &&
                  today.day == date.day;
              return _DayCell(
                date: date,
                entries: entries,
                selected: selected,
                isToday: isToday,
                onTap: () => setState(() => _selectedDay = date),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedDay(ThemeData theme) {
    final selected = _selectedDay;
    final entries = _selectedEntries;
    final label = selected == null
        ? 'Pilih tanggal'
        : DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          entries.isEmpty
              ? 'Belum ada jurnal pada tanggal ini.'
              : '${entries.length} jurnal pada tanggal ini.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          SoftCard(
            color: AppColors.surfaceAlt,
            shadow: false,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(AppIcons.journal, color: AppColors.muted, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tulis sesuatu pada hari ini untuk melihatnya di kalender.',
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
          )
        else
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CalendarEntryTile(
                entry: entry,
                onTap: () => context.push('/journal/${entry.id}'),
              ),
            ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.entries,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final List<JournalEntry> entries;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = selected ? Colors.white : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${date.day} ${DateFormat('MMMM', 'id_ID').format(date)}, '
          '${entries.length} jurnal',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: isToday && !selected
                ? Border.all(color: AppColors.primary, width: 1.4)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${date.day}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: foreground,
                  fontWeight: selected || isToday
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < entries.length && i < 3; i++)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white
                              : entries[i].isDraft
                              ? AppColors.accent
                              : AppColors.primary,
                          shape: BoxShape.circle,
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

class _CalendarEntryTile extends StatelessWidget {
  const _CalendarEntryTile({required this.entry, required this.onTap});

  final JournalEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 48,
            decoration: BoxDecoration(
              color: entry.isDraft ? AppColors.accent : AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('d').format(DateTime.parse(entry.entryDate)),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  DateFormat(
                    'MMM',
                    'id_ID',
                  ).format(DateTime.parse(entry.entryDate)),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  entry.excerpt,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(AppIcons.chevronRight, size: 16, color: AppColors.outline),
        ],
      ),
    );
  }
}
