import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../shared/widgets/soft_card.dart';
import 'consent.dart';

/// Shown on the home screen to an account that has not yet confirmed its age
/// and agreed to the terms. Until then the server keeps AI features closed.
/// Writing and reading journals are not affected.
class ConsentCard extends ConsumerWidget {
  const ConsentCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needed = ref.watch(consentNeededProvider).value;
    if (needed != true) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        color: AppColors.accentSoft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(AppIcons.gavel, color: AppColors.warning, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Setujui dulu untuk memakai fitur AI',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Menulis dan membaca jurnal tetap jalan. Companion, insight, dan '
              'memory menunggu konfirmasi usia dan persetujuanmu.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => askConsent(context, ref),
              child: const Text('Lihat dan setujui'),
            ),
          ],
        ),
      ),
    );
  }
}
