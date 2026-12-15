import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/minute_tick.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'tracker_controller.dart';
import 'tracker_models.dart';

/// The habits the user follows. No scores and no badges: a figure is a plain
/// count, and a tracker can hide it.
class TrackerListScreen extends ConsumerWidget {
  const TrackerListScreen({super.key, this.embedded = false});

  /// Inside the Pola tab, which has its own header.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackers = ref.watch(trackersProvider);
    final body = trackers.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _Failed(
        message: error is ApiException
            ? error.userMessage
            : 'Tidak bisa memuat pelacak.',
        onRetry: () => ref.invalidate(trackersProvider),
      ),
      data: (state) => state.supported
          ? _Body(state: state, embedded: embedded)
          : const EmptyState(
              icon: AppIcons.tracker,
              title: 'Belum tersedia',
              message:
                  'Pelacak belum bisa dipakai di server yang terhubung '
                  'dengan aplikasi ini.',
            ),
    );
    if (embedded) return body;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              TopBar(
                center: const Text('Pelacak'),
                actions: [
                  SoftIconButton(
                    icon: AppIcons.plus,
                    tooltip: 'Buat pelacak',
                    onPressed: trackers.value?.supported == false
                        ? null
                        : () => context.push('/trackers/new'),
                  ),
                ],
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SoftCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.state, required this.embedded});

  final TrackersState state;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now().toUtc();
    final trackers = state.shown(now);
    if (trackers.isEmpty) {
      return EmptyState(
        icon: AppIcons.tracker,
        title: 'Belum ada pelacak',
        message:
            'Catat kebiasaan yang ingin kamu hentikan atau kurangi. '
            'Hanya kamu yang melihatnya, tanpa skor dan tanpa lencana.',
        action: GradientButton(
          label: 'Buat pelacak',
          icon: AppIcons.plus,
          onPressed: () => context.push('/trackers/new'),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        try {
          await ref.read(trackersProvider.notifier).refresh();
        } catch (_) {
          // The list on screen stays; there is nothing more to say.
        }
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          embedded ? 18 : 20,
          14,
          embedded ? 18 : 20,
          embedded ? MediaQuery.paddingOf(context).bottom + 16 : 40,
        ),
        children: [
          if (!embedded) ...[
            const AccentHeading('Hal yang ingin *kamu ubah*'),
            const SizedBox(height: 6),
          ],
          Text(
            'Catatan pribadi. Kamu bisa mulai lagi kapan saja.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          if (state.pending.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Waiting(count: state.pending.length),
          ],
          const SizedBox(height: 16),
          for (final tracker in trackers) ...[
            _TrackerCard(tracker: tracker, now: now),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.surfaceAlt,
      child: Row(
        children: [
          const Icon(AppIcons.cloudOff, size: 18, color: AppColors.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count catatan menunggu koneksi. Dikirim otomatis nanti.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackerCard extends StatelessWidget {
  const _TrackerCard({required this.tracker, required this.now});

  final Tracker tracker;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return MinuteTick(builder: _card);
  }

  Widget _card(BuildContext context, DateTime now) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
    final from = tracker.summary.currentRunStartedAt ?? tracker.startedAt;
    final since = DateFormat('d MMM y, HH.mm', 'id_ID').format(from.toLocal());
    final running = tracker.showDays && tracker.isQuit
        ? elapsedText(from, now)
        : null;
    final figure = !tracker.showDays || tracker.isQuit
        ? null
        : ('${tracker.summary.urges30d}', 'dorongan, 30 hari');
    return SoftCard(
      onTap: () => context.push('/trackers/${tracker.id}'),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(tracker.kind.icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tracker.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                if (running != null)
                  Text(
                    running,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                Text('${tracker.goal.label} · sejak $since', style: muted),
              ],
            ),
          ),
          if (figure != null) ...[
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(figure.$1, style: theme.textTheme.titleLarge),
                Text(figure.$2, style: muted),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
