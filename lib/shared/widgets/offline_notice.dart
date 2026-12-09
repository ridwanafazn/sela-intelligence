import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../features/journal/sync_controller.dart';
import 'soft_card.dart';

import 'package:sela/app/theme/app_icons.dart';

class OfflineNotice extends ConsumerWidget {
  const OfflineNotice({
    super.key,
    required this.feature,
    this.message = 'Menampilkan data tersimpan. Pembaruan memerlukan koneksi.',
  });

  final String feature;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only this answer matters here, not every tick of the sync state.
    final offline = ref.watch(
      syncControllerProvider.select(
        (sync) => sync.offlineEnabled && !sync.online,
      ),
    );
    if (!offline) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        color: AppColors.surfaceAlt,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(AppIcons.wifiOff, color: AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$feature offline. $message',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
