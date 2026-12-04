import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'fixtures.dart';
import 'tone.dart';

/// Reading view of one entry: date, title, a hairline, the writing.
class DetailScreen extends StatefulWidget {
  const DetailScreen({
    super.key,
    required this.entry,
    required this.onEdit,
    required this.onOpenInsight,
  });

  final Entry entry;
  final Future<Entry?> Function() onEdit;
  final VoidCallback onOpenInsight;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    final entry = widget.entry;
    // Real data: the insight lists this entry as one of its sources.
    final onThread = insightEvidence.any((e) => e.entryId == entry.id);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Detail jurnal'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextButton(
              onPressed: () async {
                await widget.onEdit();
                if (mounted) setState(() {});
              },
              child: const Text('Ubah'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Container(
              decoration: c.card,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEEE, d MMMM y', 'id_ID').format(entry.date),
                    style: c.text(12, color: c.muted),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    entry.title.isEmpty ? 'Tanpa judul' : entry.title,
                    style: c.text(18, weight: 600, height: 1.3),
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 10),
                  Text(entry.body, style: c.text(15, height: 1.55)),
                ],
              ),
            ),
            if (onThread) ...[
              const SizedBox(height: 10),
              Material(
                color: c.tint,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onOpenInsight,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.timeline_rounded, size: 18, color: c.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Ada di benang minggu ini: $insightTitle',
                            style: c.text(13),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: c.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
