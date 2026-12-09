import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'insight_schedule_controller.dart';

import 'package:sela/app/theme/app_icons.dart';

class InsightScheduleScreen extends ConsumerStatefulWidget {
  const InsightScheduleScreen({super.key});

  @override
  ConsumerState<InsightScheduleScreen> createState() =>
      _InsightScheduleScreenState();
}

class _InsightScheduleScreenState extends ConsumerState<InsightScheduleScreen> {
  InsightScheduleController get _controller =>
      ref.read(insightScheduleProvider.notifier);

  Future<void> _save() async {
    final message = await _controller.save();
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(insightScheduleProvider);
    final loading = async.isLoading;
    final state = async.value ?? const InsightScheduleState();
    final schedule = state.schedule;
    final error = state.error;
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
                    Text('Jadwal insight', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : error != null
                    ? Center(
                        child: SoftCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(error, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _controller.reload,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                        children: [
                          Text(
                            'Refleksi otomatis',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'SELA dapat menyiapkan insight mingguan atau bulanan. '
                            'Kamu bisa mematikannya kapan saja.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          SoftCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Aktifkan jadwal',
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        state.enabled
                                            ? 'Insight dibuat otomatis sesuai jadwal.'
                                            : 'Tidak ada insight otomatis.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: AppColors.muted,
                                              height: 1.45,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Switch.adaptive(
                                  value: state.enabled,
                                  onChanged: _controller.setEnabled,
                                ),
                              ],
                            ),
                          ),
                          if (state.enabled) ...[
                            const SizedBox(height: 16),
                            SoftCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Frekuensi',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  SegmentedButton<String>(
                                    segments: const [
                                      ButtonSegment(
                                        value: 'weekly',
                                        label: Text('Mingguan'),
                                        icon: Icon(AppIcons.list),
                                      ),
                                      ButtonSegment(
                                        value: 'monthly',
                                        label: Text('Bulanan'),
                                        icon: Icon(AppIcons.calendar),
                                      ),
                                    ],
                                    selected: {state.cadence},
                                    onSelectionChanged: (selection) =>
                                        _controller.setCadence(selection.first),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (schedule != null) ...[
                            const SizedBox(height: 16),
                            SoftCard(
                              color: AppColors.surfaceAlt,
                              child: Column(
                                children: [
                                  _InfoRow(
                                    label: 'Zona waktu',
                                    value: schedule.timezone,
                                  ),
                                  if (schedule.nextRunAt != null)
                                    _InfoRow(
                                      label: 'Berikutnya',
                                      value: DateFormat(
                                        'd MMM yyyy, HH:mm',
                                        'id_ID',
                                      ).format(schedule.nextRunAt!),
                                    ),
                                  if (schedule.lastRunAt != null)
                                    _InfoRow(
                                      label: 'Terakhir',
                                      value: DateFormat(
                                        'd MMM yyyy, HH:mm',
                                        'id_ID',
                                      ).format(schedule.lastRunAt!),
                                    ),
                                  if (schedule.budgetBlocked)
                                    const _InfoRow(
                                      label: 'Status',
                                      value: 'Budget AI sedang habis',
                                      warning: true,
                                    ),
                                ],
                              ),
                            ),
                          ],
                          if (state.enabled) ...[
                            const SizedBox(height: 12),
                            Text(
                              'SELA mengirim pengingat lokal saat jadwal berikutnya tiba. '
                              'Izin notifikasi diminta saat kamu menyimpan jadwal.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.muted,
                                height: 1.45,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: state.saving ? null : _save,
                            child: Text(
                              state.saving ? 'Menyimpan...' : 'Simpan jadwal',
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.warning = false,
  });

  final String label;
  final String value;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                color: warning ? AppColors.warning : AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
