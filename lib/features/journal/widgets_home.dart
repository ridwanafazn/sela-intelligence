import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import 'journal_models.dart';

DateTime entryDay(JournalEntry entry) =>
    DateUtils.dateOnly(DateTime.tryParse(entry.entryDate) ?? entry.createdAt);

/// Monday of the week [day] falls in.
DateTime weekStart(DateTime day) =>
    DateUtils.addDaysToDate(DateUtils.dateOnly(day), 1 - day.weekday);

/// One entry in a list: its day, title, opening words, and the themes it
/// carries. [themes] is null where themes are not known.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    this.themes,
    this.highlight = '',
  });

  final JournalEntry entry;
  final VoidCallback onTap;
  final List<String>? themes;

  /// Words to mark in the title and opening line, when searching.
  final String highlight;

  /// The excerpt, starting just before the searched words when they sit
  /// further into the entry.
  String get _opening {
    final all = entry.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    final at = highlight.isEmpty
        ? -1
        : all.toLowerCase().indexOf(highlight.toLowerCase());
    return at <= 24 ? entry.excerpt : '...${all.substring(at - 16)}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (String, Color, Color, IconData)? state = entry.conflict
        ? ('Konflik', AppColors.error, AppColors.errorSoft, AppIcons.warning)
        : entry.pendingSync
        ? ('Menunggu', AppColors.warning, AppColors.surfaceAlt, AppIcons.sync)
        : entry.isDraft
        ? ('Draf', AppColors.primary, AppColors.accentSoft, AppIcons.pencil)
        : null;
    final names = themes;
    return Semantics(
      button: true,
      label:
          '${entry.displayTitle}. ${entry.isDraft ? 'Draf. ' : ''}'
          '${entry.pendingSync ? 'Menunggu sinkronisasi. ' : ''}'
          '${entry.conflict ? 'Konflik sinkronisasi. ' : ''}'
          '${entry.excerpt}',
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DateTile(entryDay(entry)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Marked(entry.displayTitle, highlight, text.titleSmall),
                  _Marked(_opening, highlight, text.bodySmall),
                  if (names != null && !entry.isDraft)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        names.isEmpty ? 'Belum ada tema' : names.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall?.copyWith(fontSize: 11),
                      ),
                    ),
                  if (state != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: state.$3,
                        borderRadius: BorderRadius.circular(999),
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
    );
  }
}

/// One line with every match of [words] tinted.
class _Marked extends StatelessWidget {
  const _Marked(this.value, this.words, this.style);

  final String value;
  final String words;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    var from = 0;
    if (words.isNotEmpty) {
      final matches = RegExp(
        RegExp.escape(words),
        caseSensitive: false,
      ).allMatches(value);
      for (final match in matches) {
        spans
          ..add(TextSpan(text: value.substring(from, match.start)))
          ..add(
            TextSpan(
              text: match[0],
              style: TextStyle(backgroundColor: ThemeHue.at(2).tint),
            ),
          );
        from = match.end;
      }
    }
    spans.add(TextSpan(text: value.substring(from)));
    return Text.rich(
      TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}
