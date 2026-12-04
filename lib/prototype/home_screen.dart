import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'fixtures.dart';
import 'thread.dart';
import 'tone.dart';

typedef WriteCallback = Future<Entry?> Function({Entry? entry, String? prompt});
typedef ReadCallback = Future<void> Function(Entry entry);

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.entries,
    required this.onWrite,
    required this.onRead,
    required this.onOpenInsight,
    required this.onToggleTheme,
  });

  final List<Entry> entries;
  final WriteCallback onWrite;
  final ReadCallback onRead;
  final VoidCallback onOpenInsight;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const side = EdgeInsets.symmetric(horizontal: 16);
    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEEE, d MMMM', 'id_ID').format(today),
                  style: c.text(12, color: c.muted),
                ),
              ),
              IconButton(
                onPressed: onToggleTheme,
                iconSize: 20,
                tooltip: isDark ? 'Mode terang' : 'Mode gelap',
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: side,
          child: Text(
            'Malam, Raka. Apa yang paling nempel hari ini?',
            style: c.text(20, weight: 600, height: 1.3),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: side,
          child: _Compose(onWrite: onWrite),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: side,
          child: _Week(entries: entries),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: side,
          child: _ThreadTeaser(entries: entries, onTap: onOpenInsight),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text('Jurnal terbaru', style: c.text(15, weight: 600)),
        ),
        Padding(
          padding: side,
          child: Material(
            color: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: c.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) const Divider(),
                  _Row(entry: entries[i], onTap: () => onRead(entries[i])),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One card to start writing: blank, or from a prompt.
class _Compose extends StatelessWidget {
  const _Compose({required this.onWrite});

  final WriteCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => onWrite(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tulis di sini…',
                      style: c.text(14, color: c.muted),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => onWrite(),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Tulis'),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                for (final prompt in prompts)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: OutlinedButton(
                      onPressed: () => onWrite(prompt: prompt),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 30),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(prompt.replaceAll(':', '')),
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

class _Week extends StatelessWidget {
  const _Week({required this.entries});

  final List<Entry> entries;

  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final days = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];
    final written = [
      for (var i = 0; i < 7; i++)
        if (entries.any((e) => DateUtils.isSameDay(e.date, days[i]))) i,
    ];
    return Semantics(
      label: 'Minggu ini kamu menulis di ${written.length} hari.',
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            children: [
              for (final day in days)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        DateFormat('E', 'id_ID').format(day),
                        maxLines: 1,
                        softWrap: false,
                        style: c.text(11, color: c.muted),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: DateUtils.isSameDay(day, today)
                              ? c.tint
                              : null,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${day.day}',
                          style: c.text(14, weight: 600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 14,
            width: double.infinity,
            child: CustomPaint(
              painter: WeekThread(written: written, color: c.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadTeaser extends StatelessWidget {
  const _ThreadTeaser({required this.entries, required this.onTap});

  final List<Entry> entries;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    final sources = [
      for (final item in insightEvidence)
        entries.firstWhere((e) => e.id == item.entryId),
    ];
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Benang merah minggu ini',
                      style: c.text(12, weight: 600, color: c.accent),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: c.muted),
                ],
              ),
              const SizedBox(height: 4),
              Text(insightTitle, style: c.text(15, weight: 600, height: 1.3)),
              const SizedBox(height: 8),
              for (var i = 0; i < sources.length; i++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 12,
                        child: CustomPaint(
                          painter: ThreadSegment(
                            color: c.accent,
                            ground: c.surface,
                            first: i == 0,
                            last: i == sources.length - 1,
                            sway: i.isEven ? 3 : -3,
                            progress: 1,
                            knotY: 9,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${DateFormat('d MMM', 'id_ID').format(sources[i].date)}  ·  ${sources[i].title}',
                            style: c.text(13, color: c.muted),
                          ),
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

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.onTap});

  final Entry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.date.day}',
                    style: c.text(16, weight: 600, height: 1.2),
                  ),
                  Text(
                    DateFormat('MMM', 'id_ID').format(entry.date),
                    style: c.text(11, color: c.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title.isEmpty ? 'Tanpa judul' : entry.title,
                    style: c.text(14, weight: 600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: c.text(13, color: c.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
