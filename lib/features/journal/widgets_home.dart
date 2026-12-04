import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import 'journal_models.dart';
import 'journal_templates.dart';

DateTime entryDay(JournalEntry entry) =>
    DateUtils.dateOnly(DateTime.tryParse(entry.entryDate) ?? entry.createdAt);

/// Monday of the week [day] falls in.
DateTime weekStart(DateTime day) =>
    DateUtils.addDaysToDate(DateUtils.dateOnly(day), 1 - day.weekday);

/// This week drawn as one line, with a filled station on every written day.
/// It reports what happened; it does not count a streak.
class WeekLine extends StatelessWidget {
  const WeekLine({super.key, required this.entries, required this.today});

  final List<JournalEntry> entries;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final monday = weekStart(today);
    final days = [
      for (var i = 0; i < 7; i++) DateUtils.addDaysToDate(monday, i),
    ];
    final written = {for (final entry in entries) entryDay(entry)};
    final count = days.where(written.contains).length;
    final labels = Theme.of(context).textTheme.labelSmall;
    return Semantics(
      label: 'Minggu ini kamu menulis di $count hari.',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                children: [
                  Text(
                    DateFormat('E', 'id_ID').format(days[i]),
                    maxLines: 1,
                    softWrap: false,
                    style: labels?.copyWith(color: AppColors.onPrimaryMuted),
                  ),
                  SizedBox(
                    height: 24,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _Station(
                        first: i == 0,
                        last: i == 6,
                        filled: written.contains(days[i]),
                        today: DateUtils.isSameDay(days[i], today),
                      ),
                    ),
                  ),
                  Text(
                    '${days[i].day}',
                    style: labels?.copyWith(
                      color: Colors.white,
                      fontWeight: DateUtils.isSameDay(days[i], today)
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Station extends CustomPainter {
  const _Station({
    required this.first,
    required this.last,
    required this.filled,
    required this.today,
  });

  final bool first, last, filled, today;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 3;
    if (!first) canvas.drawLine(Offset(0, center.dy), center, line);
    if (!last) canvas.drawLine(center, Offset(size.width, center.dy), line);
    if (today) {
      canvas.drawCircle(
        center,
        11,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawCircle(
      center,
      7,
      Paint()..color = filled ? Colors.white : AppColors.primary,
    );
    if (!filled) {
      canvas.drawCircle(
        center,
        6,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_Station old) =>
      old.filled != filled || old.today != today;
}

/// Four starting lines, each in its own colour.
class TemplatePicker extends StatelessWidget {
  const TemplatePicker({super.key, required this.onPick});

  final ValueChanged<JournalTemplate> onPick;

  @override
  Widget build(BuildContext context) {
    Widget tile(JournalTemplate template) => Expanded(
      child: Material(
        color: template.tint,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onPick(template),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: template.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      template.label,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: template.color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    const all = JournalTemplate.all;
    return Column(
      children: [
        for (var row = 0; row < all.length; row += 2) ...[
          if (row > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(all[row]),
                const SizedBox(width: 8),
                tile(all[row + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One entry in the list: its day, title, opening words, and a dot for each
/// template line it holds.
class JournalRow extends StatelessWidget {
  const JournalRow({super.key, required this.entry, required this.onTap});

  final JournalEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final day = entryDay(entry);
    final used = JournalTemplate.usedIn(entry.content);
    final (String, Color, Color, IconData)? state = entry.conflict
        ? ('Konflik', AppColors.error, AppColors.errorSoft, AppIcons.warning)
        : entry.pendingSync
        ? ('Menunggu', AppColors.warning, AppColors.surfaceAlt, AppIcons.sync)
        : entry.isDraft
        ? ('Draf', AppColors.primary, AppColors.accentSoft, AppIcons.pencil)
        : null;
    return Semantics(
      button: true,
      label:
          '${entry.displayTitle}. ${entry.isDraft ? 'Draf. ' : ''}'
          '${entry.pendingSync ? 'Menunggu sinkronisasi. ' : ''}'
          '${entry.conflict ? 'Konflik sinkronisasi. ' : ''}'
          '${entry.excerpt}',
      child: Material(
        color: AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(34),
                  child: Column(
                    children: [
                      Text(
                        '${day.day}',
                        style: text.headlineSmall?.copyWith(
                          color: AppColors.primary,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        DateFormat('MMM', 'id_ID').format(day),
                        style: text.labelSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium,
                            ),
                          ),
                          for (final template in used)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Tooltip(
                                message: template.label,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: template.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.excerpt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                      if (state != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: state.$3,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(state.$4, size: 13, color: state.$2),
                              const SizedBox(width: 4),
                              Text(
                                state.$1,
                                style: text.labelSmall?.copyWith(
                                  color: state.$2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
