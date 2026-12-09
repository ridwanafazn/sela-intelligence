import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import 'tracker_controller.dart';
import 'tracker_models.dart';

/// Pick what to follow, what for, and when it began.
class TrackerCreateScreen extends ConsumerStatefulWidget {
  const TrackerCreateScreen({super.key});

  @override
  ConsumerState<TrackerCreateScreen> createState() =>
      _TrackerCreateScreenState();
}

class _TrackerCreateScreenState extends ConsumerState<TrackerCreateScreen> {
  final _name = TextEditingController();
  TrackerKind? _kind;
  TrackerGoal _goal = TrackerGoal.quit;
  bool _goalChosen = false;
  bool _showDays = true;
  late DateTime _from = _today();
  bool _saving = false;
  String? _error;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _isToday => _from == _today();

  void _pick(TrackerKind kind) {
    setState(() {
      _kind = kind;
      _error = null;
      if (!_goalChosen) _goal = kind.usualGoal;
    });
  }

  Future<void> _pickDate() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _from,
      firstDate: DateTime(today.year - 10),
      lastDate: today,
    );
    if (picked != null) {
      setState(() => _from = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    final kind = _kind;
    if (kind == null) {
      setState(() => _error = 'Pilih dulu yang ingin kamu lacak.');
      return;
    }
    if (kind == TrackerKind.other && _name.text.trim().isEmpty) {
      setState(() => _error = 'Beri nama pelacak ini.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // A day in the past starts at this time of day, so the count is whole
      // days from then.
      final now = DateTime.now();
      final startedAt = _isToday
          ? null
          : DateTime(
              _from.year,
              _from.month,
              _from.day,
              now.hour,
              now.minute,
            ).toUtc();
      final tracker = await ref
          .read(trackersProvider.notifier)
          .create(
            kind: kind,
            goal: _goal,
            name: _name.text,
            showDays: _showDays,
            startedAt: startedAt,
          );
      if (mounted) context.pushReplacement('/trackers/${tracker.id}');
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.code == 'VALIDATION_ERROR'
              ? 'Isian belum sesuai. Periksa nama dan tanggalnya.'
              : error.userMessage;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.muted,
      height: 1.45,
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              const TopBar(center: Text('Pelacak baru')),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                  children: [
                    const AccentHeading('Apa yang ingin *kamu ubah*?'),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final kind in TrackerKind.values)
                          ChoiceChip(
                            avatar: Icon(
                              kind.icon,
                              size: 18,
                              color: _kind == kind
                                  ? Colors.white
                                  : AppColors.primary,
                            ),
                            label: Text(kind.label),
                            selected: _kind == kind,
                            onSelected: (_) => _pick(kind),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _name,
                      maxLength: 40,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: _kind == TrackerKind.other
                            ? 'Nama'
                            : 'Nama (boleh dikosongkan)',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 14),
                    SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tujuan', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          SegmentedButton<TrackerGoal>(
                            segments: [
                              for (final goal in TrackerGoal.values)
                                ButtonSegment(
                                  value: goal,
                                  label: Text(goal.label),
                                ),
                            ],
                            selected: {_goal},
                            onSelectionChanged: (value) => setState(() {
                              _goal = value.first;
                              _goalChosen = true;
                            }),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _goal == TrackerGoal.quit
                                ? 'SELA menghitung hari sejak kamu mulai atau '
                                      'mulai lagi.'
                                : 'SELA menghitung dorongan yang kamu catat, '
                                      'bukan hari.',
                            style: muted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SoftCard(
                      onTap: _pickDate,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mulai',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _isToday
                                      ? 'Hari ini'
                                      : DateFormat(
                                          'd MMMM y',
                                          'id_ID',
                                        ).format(_from),
                                  style: muted,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            AppIcons.calendar,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SoftCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tampilkan jumlah hari',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Matikan kalau angka hari terasa membebani.',
                                  style: muted,
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: _showDays,
                            onChanged: (value) =>
                                setState(() => _showDays = value),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    GradientButton(
                      label: 'Simpan',
                      loading: _saving,
                      onPressed: _save,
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
