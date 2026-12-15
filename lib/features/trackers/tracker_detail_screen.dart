import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/minute_tick.dart';
import '../../shared/widgets/pick_moment.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import 'tracker_controller.dart';
import 'tracker_models.dart';

enum _Menu { edit, archive, delete }

/// One tracker: where the count stands, a few plain figures, three ways to log,
/// and the history. A slip is "mulai lagi" and the history stays.
class TrackerDetailScreen extends ConsumerWidget {
  const TrackerDetailScreen({super.key, required this.trackerId});

  final String trackerId;

  void _say(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _log(
    BuildContext context,
    WidgetRef ref,
    TrackerEventKind kind, {
    String? note,
    DateTime? at,
  }) async {
    try {
      final sent = await ref
          .read(trackersProvider.notifier)
          .log(trackerId, kind, note: note, occurredAt: at);
      if (context.mounted) {
        _say(
          context,
          sent ? 'Tercatat.' : 'Tersimpan di HP. Dikirim saat ada koneksi.',
        );
      }
    } on ApiException catch (error) {
      if (context.mounted) _say(context, error.userMessage);
    }
  }

  Future<void> _urge(BuildContext context, WidgetRef ref) =>
      _log(context, ref, TrackerEventKind.urge);

  DateTime? _began(WidgetRef ref) => ref
      .read(trackersProvider)
      .value
      ?.find(trackerId, DateTime.now().toUtc())
      ?.startedAt;

  /// An urge that happened earlier than now.
  Future<void> _earlierUrge(BuildContext context, WidgetRef ref) async {
    final at = await pickMoment(context, first: _began(ref));
    if (at != null && context.mounted) {
      await _log(context, ref, TrackerEventKind.urge, at: at);
    }
  }

  Future<void> _slip(BuildContext context, WidgetRef ref) async {
    final entry = await _askNote(
      context,
      first: _began(ref),
      title: 'Mulai lagi?',
      message:
          'Hitungan hari dimulai dari awal. Riwayatmu tetap ada, dan '
          'rentang terpanjangmu tidak hilang.',
      confirm: 'Mulai lagi',
    );
    if (entry != null && context.mounted) {
      await _log(
        context,
        ref,
        TrackerEventKind.slip,
        note: entry.note,
        at: entry.at,
      );
    }
  }

  Future<void> _note(BuildContext context, WidgetRef ref) async {
    final entry = await _askNote(
      context,
      first: _began(ref),
      title: 'Catatan',
      message: 'Apa yang sedang kamu rasakan atau pikirkan?',
      confirm: 'Simpan',
      required: true,
    );
    if (entry != null && context.mounted) {
      await _log(
        context,
        ref,
        TrackerEventKind.note,
        note: entry.note,
        at: entry.at,
      );
    }
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Tracker tracker,
  ) async {
    final name = TextEditingController(text: tracker.name ?? '');
    var goal = tracker.goal;
    var showDays = tracker.showDays;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, setState) => AlertDialog(
          title: const Text('Ubah pelacak'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: name,
                maxLength: 40,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<TrackerGoal>(
                segments: [
                  for (final g in TrackerGoal.values)
                    ButtonSegment(value: g, label: Text(g.label)),
                ],
                selected: {goal},
                onSelectionChanged: (value) =>
                    setState(() => goal = value.first),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan jumlah hari'),
                value: showDays,
                onChanged: (value) => setState(() => showDays = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    final text = name.text;
    name.dispose();
    if (saved != true || !context.mounted) return;
    try {
      await ref
          .read(trackersProvider.notifier)
          .edit(tracker.id, name: text, goal: goal, showDays: showDays);
    } on ApiException catch (error) {
      if (context.mounted) _say(context, error.userMessage);
    }
  }

  Future<void> _archive(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(trackersProvider.notifier).edit(trackerId, archived: true);
      if (context.mounted) context.pop();
    } on ApiException catch (error) {
      if (context.mounted) _say(context, error.userMessage);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus pelacak ini?'),
        content: const Text(
          'Semua catatannya ikut terhapus dan tidak bisa dikembalikan. '
          'Kalau hanya ingin berhenti melihatnya, arsipkan saja.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    try {
      await ref.read(trackersProvider.notifier).remove(trackerId);
      if (context.mounted) context.pop();
    } on ApiException catch (error) {
      if (context.mounted) _say(context, error.userMessage);
    }
  }

  Future<void> _removeEvent(
    BuildContext context,
    WidgetRef ref,
    TrackerEvent event,
  ) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus catatan ini?'),
        content: const Text('Hitungan akan disesuaikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    try {
      await ref.read(trackersProvider.notifier).removeEvent(trackerId, event);
    } on ApiException catch (error) {
      if (context.mounted) _say(context, error.userMessage);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now().toUtc();
    final tracker = ref
        .watch(trackersProvider)
        .whenData((state) => state.find(trackerId, now))
        .value;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              TopBar(
                center: Text(tracker?.title ?? 'Pelacak'),
                actions: [
                  if (tracker != null)
                    PopupMenuButton<_Menu>(
                      tooltip: 'Lainnya',
                      icon: const Icon(AppIcons.more),
                      onSelected: (value) => switch (value) {
                        _Menu.edit => _edit(context, ref, tracker),
                        _Menu.archive => _archive(context, ref),
                        _Menu.delete => _delete(context, ref),
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: _Menu.edit, child: Text('Ubah')),
                        PopupMenuItem(
                          value: _Menu.archive,
                          child: Text('Arsipkan'),
                        ),
                        PopupMenuItem(
                          value: _Menu.delete,
                          child: Text('Hapus'),
                        ),
                      ],
                    ),
                ],
              ),
              Expanded(
                child: tracker == null
                    ? const Center(child: CircularProgressIndicator())
                    : _Body(
                        tracker: tracker,
                        now: now,
                        onUrge: () => _urge(context, ref),
                        onEarlierUrge: () => _earlierUrge(context, ref),
                        onSlip: () => _slip(context, ref),
                        onNote: () => _note(context, ref),
                        onRemoveEvent: (event) =>
                            _removeEvent(context, ref, event),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _Entry = ({String note, DateTime? at});

/// A short sheet with a note and when it happened. Null when cancelled; no time
/// means now.
Future<_Entry?> _askNote(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  bool required = false,
  DateTime? first,
}) {
  final controller = TextEditingController();
  DateTime? at;
  return showModalBottomSheet<_Entry>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(sheet).bottom,
      ),
      child: StatefulBuilder(
        builder: (sheet, setState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(sheet).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              message,
              style: Theme.of(sheet).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              minLines: 2,
              maxLength: 500,
              autofocus: required,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: required ? 'Catatan' : 'Catatan (boleh kosong)',
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final picked = await pickMoment(
                  sheet,
                  initial: at,
                  first: first,
                );
                if (picked != null) setState(() => at = picked);
              },
              icon: const Icon(AppIcons.schedule, size: 18),
              label: Text(
                at == null
                    ? 'Waktu: sekarang'
                    : 'Waktu: ${DateFormat('d MMM, HH.mm', 'id_ID').format(at!)}',
              ),
            ),
            const SizedBox(height: 8),
            GradientButton(
              label: confirm,
              onPressed: required && controller.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(sheet, (
                      note: controller.text.trim(),
                      at: at,
                    )),
            ),
          ],
        ),
      ),
    ),
  ).whenComplete(controller.dispose);
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.tracker,
    required this.now,
    required this.onUrge,
    required this.onEarlierUrge,
    required this.onSlip,
    required this.onNote,
    required this.onRemoveEvent,
  });

  final Tracker tracker;
  final DateTime now;
  final VoidCallback onUrge;
  final VoidCallback onEarlierUrge;
  final VoidCallback onSlip;
  final VoidCallback onNote;
  final void Function(TrackerEvent event) onRemoveEvent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final events = ref.watch(trackerEventsProvider(tracker.id));
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.muted,
      height: 1.45,
    );
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        try {
          await ref.read(trackersProvider.notifier).refresh();
        } catch (_) {
          // What is on screen stays.
        }
        ref.invalidate(trackerEventsProvider(tracker.id));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  tracker.kind.icon,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tracker.title, style: theme.textTheme.titleLarge),
                    Text(
                      '${tracker.goal.label} · ${tracker.kind.label}',
                      style: muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          MinuteTick(
            builder: (_, now) => _Figure(tracker: tracker, now: now),
          ),
          if (tracker.pending > 0) ...[
            const SizedBox(height: 10),
            Text('${tracker.pending} catatan menunggu koneksi.', style: muted),
          ],
          const SizedBox(height: 14),
          GradientButton(
            label: 'Ada dorongan',
            icon: AppIcons.urge,
            onPressed: onUrge,
          ),
          Align(
            child: TextButton(
              onPressed: onEarlierUrge,
              child: const Text('Dorongan tadi? Pilih jamnya'),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onSlip,
                  icon: const Icon(AppIcons.restart, size: 18),
                  label: const Text('Mulai lagi'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onNote,
                  icon: const Icon(AppIcons.note, size: 18),
                  label: const Text('Catatan'),
                ),
              ),
            ],
          ),
          if (tracker.kind.needsCare) ...[
            const SizedBox(height: 14),
            SoftCard(
              color: AppColors.surfaceAlt,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(AppIcons.info, size: 18, color: AppColors.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Berhenti mendadak dari ${tracker.kind == TrackerKind.alcohol ? 'alkohol' : 'obat atau narkoba'} '
                      'bisa berbahaya. Bicarakan dulu dengan dokter atau '
                      'layanan kesehatan sebelum berhenti total.'
                      '${tracker.kind == TrackerKind.substances ? ' Pusat panggilan BNN (184) bisa memberi informasi layanan rehabilitasi.' : ''}',
                      style: muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          const SectionTitle('Riwayat'),
          const SizedBox(height: 8),
          events.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Text(
              error is ApiException
                  ? error.userMessage
                  : 'Tidak bisa memuat riwayat.',
              style: muted,
            ),
            data: (items) => items.isEmpty
                ? Text('Belum ada catatan.', style: muted)
                : Column(
                    children: [
                      for (final event in items)
                        _EventRow(
                          event: event,
                          onRemove: () => onRemoveEvent(event),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.tracker, required this.now});

  final Tracker tracker;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
    final summary = tracker.summary;
    final days = tracker.runDays(now);
    final longest = tracker.longestDays(now);
    final from = DateFormat('d MMM y, HH.mm', 'id_ID');

    final String big;
    final String caption;
    if (!tracker.showDays) {
      big = '';
      caption = 'Hitungan disembunyikan.';
    } else if (tracker.isQuit && days != null) {
      final since = summary.currentRunStartedAt ?? tracker.startedAt;
      big = elapsedText(since, now);
      caption =
          'berjalan, sejak '
          '${from.format(since.toLocal())}';
    } else {
      big = '${summary.urges30d}';
      caption = 'dorongan dalam 30 hari terakhir';
    }

    final stats = <(String, String)>[
      if (tracker.showDays && tracker.isQuit && longest != null)
        ('Terpanjang', '$longest hari'),
      if (tracker.showDays) ('Sejak mulai', '${tracker.totalDays(now)} hari'),
      ('Mulai lagi', '${summary.slipCount} kali'),
      if (tracker.isQuit) ('Dorongan, 30 hari', '${summary.urges30d}'),
    ];

    return SoftCard(
      color: AppColors.primaryContainer,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (big.isNotEmpty)
            Text(
              big,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: AppColors.deep,
              ),
            ),
          Text(caption, style: muted?.copyWith(color: AppColors.deep)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 22,
            runSpacing: 10,
            children: [
              for (final stat in stats)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stat.$2, style: theme.textTheme.titleMedium),
                    Text(stat.$1, style: muted),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.onRemove});

  final TrackerEvent event;
  final VoidCallback onRemove;

  static IconData _icon(TrackerEventKind kind) => switch (kind) {
    TrackerEventKind.urge => AppIcons.urge,
    TrackerEventKind.slip => AppIcons.restart,
    TrackerEventKind.start => AppIcons.flag,
    TrackerEventKind.note => AppIcons.note,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final when = DateFormat(
      'd MMM, HH.mm',
      'id_ID',
    ).format(event.occurredAt.toLocal());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon(event.kind), size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.pending
                      ? '${event.kind.label} · menunggu koneksi'
                      : event.kind.label,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  when,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
                if (event.note != null) ...[
                  const SizedBox(height: 4),
                  Text(event.note!, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus catatan',
            visualDensity: VisualDensity.compact,
            icon: const Icon(AppIcons.delete, size: 18),
            color: AppColors.muted,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
