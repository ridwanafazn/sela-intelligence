import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'fixtures.dart';
import 'home_screen.dart' show ReadCallback, WriteCallback;
import 'thread.dart';
import 'tone.dart';

class InsightScreen extends StatefulWidget {
  const InsightScreen({
    super.key,
    required this.entries,
    required this.onWrite,
    required this.onRead,
  });

  final List<Entry> entries;
  final WriteCallback onWrite;
  final ReadCallback onRead;

  @override
  State<InsightScreen> createState() => _InsightScreenState();
}

class _InsightScreenState extends State<InsightScreen> {
  bool _fullSummary = false;
  String? _feedback;

  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    const side = EdgeInsets.symmetric(horizontal: 16);
    return ListView(
      padding: const EdgeInsets.only(top: 14, bottom: 24),
      children: [
        Padding(
          padding: side,
          child: Text(
            'Minggu $insightPeriod',
            style: c.text(12, color: c.muted),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Text(
            insightTitle,
            style: c.text(20, weight: 600, height: 1.3),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            insightSummary,
            maxLines: _fullSummary ? null : 3,
            overflow: _fullSummary ? null : TextOverflow.ellipsis,
            style: c.text(14, height: 1.55),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _fullSummary = !_fullSummary),
              child: Text(_fullSummary ? 'Ringkas' : 'Baca lengkap'),
            ),
          ),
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
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              // The thread is drawn down through the pages once.
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? 1 : 0, end: 1),
                duration: still
                    ? Duration.zero
                    : const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Column(
                  children: [
                    for (var i = 0; i < insightEvidence.length; i++)
                      _knot(i, value),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: side,
          child: Container(
            decoration: BoxDecoration(
              color: c.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insightQuestion,
                  style: c.text(15, weight: 600, height: 1.4),
                ),
                const SizedBox(height: 6),
                FilledButton.icon(
                  onPressed: () => widget.onWrite(prompt: insightQuestion),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Jawab di jurnal'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Divider(),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            dense: true,
            tilePadding: side,
            childrenPadding: side,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            iconColor: c.ink,
            collapsedIconColor: c.muted,
            title: Text('Cara SELA membacanya', style: c.text(14, weight: 600)),
            children: [
              for (final (title, body) in insightReading) ...[
                Text(title, style: c.text(12, weight: 600, color: c.muted)),
                const SizedBox(height: 2),
                Text(body, style: c.text(14, height: 1.55)),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ini tafsiran, bukan fakta. Keyakinannya sedang. Menurutmu?',
                style: c.text(13, color: c.muted),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  for (final label in const ['Sesuai', 'Koreksi', 'Tolak'])
                    OutlinedButton(
                      onPressed: () => setState(() => _feedback = label),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _feedback == label ? c.tint : null,
                      ),
                      child: Text(label),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// One source on the thread: date, the entry's own title and opening words,
  /// then SELA's note about it.
  Widget _knot(int i, double value) {
    final c = Tone.of(context);
    final evidence = insightEvidence[i];
    final entry = widget.entries.firstWhere((e) => e.id == evidence.entryId);
    final last = i == insightEvidence.length - 1;
    return InkWell(
      onTap: () => widget.onRead(entry),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(width: 8),
            SizedBox(
              width: 16,
              child: CustomPaint(
                painter: ThreadSegment(
                  color: c.accent,
                  ground: c.surface,
                  first: i == 0,
                  last: last,
                  sway: i.isEven ? 4 : -4,
                  progress: (value * insightEvidence.length - i).clamp(0, 1),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(0, 4, 14, last ? 4 : 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, d MMM', 'id_ID').format(entry.date),
                      style: c.text(12, color: c.muted),
                    ),
                    Text(entry.title, style: c.text(14, weight: 600)),
                    const SizedBox(height: 2),
                    Text(
                      entry.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: c.text(13, color: c.muted),
                    ),
                    const SizedBox(height: 4),
                    Text(evidence.note, style: c.text(13)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
