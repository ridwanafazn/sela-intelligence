import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'insight_models.dart';
import 'insight_repository.dart';

class InsightScheduleScreen extends ConsumerStatefulWidget {
  const InsightScheduleScreen({super.key});

  @override
  ConsumerState<InsightScheduleScreen> createState() =>
      _InsightScheduleScreenState();
}

class _InsightScheduleScreenState extends ConsumerState<InsightScheduleScreen> {
  InsightSchedule? _schedule;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  bool _enabled = false;
  String _cadence = 'weekly';

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final schedule = await ref.read(insightRepositoryProvider).schedule();
      if (!mounted) {
        return;
      }
      setState(() {
        _schedule = schedule;
        _enabled = schedule.enabled;
        _cadence = schedule.cadence ?? 'weekly';
      });
      await _syncReminder(schedule, requestPermission: false);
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
        setState(() => _error = 'Tidak bisa memuat jadwal insight.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final schedule = await ref
          .read(insightRepositoryProvider)
          .updateSchedule(
            enabled: _enabled,
            cadence: _enabled ? _cadence : null,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _schedule = schedule;
        _enabled = schedule.enabled;
        _cadence = schedule.cadence ?? 'weekly';
      });
      await _syncReminder(schedule, requestPermission: schedule.enabled);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            schedule.enabled
                ? 'Jadwal insight disimpan.'
                : 'Jadwal insight dimatikan.',
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _syncReminder(
    InsightSchedule schedule, {
    required bool requestPermission,
  }) async {
    final notifications = ref.read(notificationServiceProvider);
    if (!schedule.enabled || schedule.nextRunAt == null) {
      await notifications.cancelInsightReminder();
      return;
    }
    var allowed = true;
    if (requestPermission) {
      allowed = await notifications.requestPermission();
    }
    if (!allowed) {
      await notifications.cancelInsightReminder();
      return;
    }
    await notifications.scheduleInsightReminder(
      at: schedule.nextRunAt!,
      cadence: schedule.cadence ?? 'weekly',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final schedule = _schedule;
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
                      icon: Icons.arrow_back,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 12),
                    Text('Jadwal insight', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: SoftCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _load,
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
                                        _enabled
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
                                  value: _enabled,
                                  onChanged: (value) =>
                                      setState(() => _enabled = value),
                                ),
                              ],
                            ),
                          ),
                          if (_enabled) ...[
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
                                        icon: Icon(Icons.view_week_outlined),
                                      ),
                                      ButtonSegment(
                                        value: 'monthly',
                                        label: Text('Bulanan'),
                                        icon: Icon(
                                          Icons.calendar_month_outlined,
                                        ),
                                      ),
                                    ],
                                    selected: {_cadence},
                                    onSelectionChanged: (selection) => setState(
                                      () => _cadence = selection.first,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (schedule != null) ...[
                            const SizedBox(height: 16),
                            SoftCard(
                              color: AppColors.surfaceAlt,
                              shadow: false,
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
                          if (_enabled) ...[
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
                            onPressed: _saving ? null : _save,
                            child: Text(
                              _saving ? 'Menyimpan...' : 'Simpan jadwal',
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
