import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../core/providers.dart';
import '../journal/sync_controller.dart';

/// Signs out only after the person agrees. Signing out wipes the local store,
/// so entries that were never sent would be lost: send them first, and if some
/// are still waiting, say how many and let the person back out.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final service = ref.read(syncServiceProvider);
  var unsent = await service.pendingCount();
  if (unsent > 0) {
    // Not SyncController.syncNow: on an expired session it signs out by
    // itself, which is exactly the loss this dialog exists to prevent.
    try {
      await service.sync();
    } catch (_) {
      // Offline or failing: the count below says what is still unsent.
    }
    unsent = await service.pendingCount();
    await ref.read(syncControllerProvider.notifier).refreshStatus();
  }
  if (!context.mounted) {
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        unsent == 0 ? 'Keluar dari akun?' : '$unsent entri belum terkirim',
      ),
      content: Text(
        unsent == 0
            ? 'Jurnal yang sudah tersinkron tetap ada di akunmu.'
            : 'Entri ini hanya ada di HP ini dan akan hilang kalau kamu '
                  'keluar. Sambungkan internet, buka lagi Profil, lalu coba '
                  'keluar supaya entri terkirim dulu.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: unsent == 0
              ? null
              : FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.pop(context, true),
          child: Text(unsent == 0 ? 'Keluar' : 'Keluar dan hapus'),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await ref.read(authControllerProvider.notifier).logout();
  }
}
