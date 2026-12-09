import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/device/device_store.dart';
import '../../shared/widgets/sela_mark.dart';
import '../../shared/widgets/sela_ui.dart';
import '../auth/session_notice.dart';
import '../themes/theme_models.dart';
import '../themes/theme_widgets.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  /// Sends someone who has old writing to the paste screen once they are in.
  Future<void> _startWithOldWriting(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(deviceStoreProvider)
          .write(DeviceStore.startWithPasteKey, '1');
    } catch (_) {
      // The shortcut is a convenience; signing up works without it.
    }
    if (context.mounted) context.go('/privacy');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              Row(
                children: [
                  const SelaMark(size: 34),
                  const SizedBox(width: 6),
                  Text(
                    'SELA',
                    style: theme.textTheme.titleMedium?.copyWith(
                      letterSpacing: 3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AccentHeading(
                'Tulis apa saja.\nLihat apa yang\n*terus kembali*.',
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Kejadian hari ini, cerita lama, atau hal yang cuma lewat.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              const SessionNotice(),
              const _Example(),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 50)),
                iconAlignment: IconAlignment.end,
                onPressed: () => context.go('/privacy'),
                icon: const Icon(AppIcons.arrowRight, size: 18),
                label: const Text('Mulai menulis'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 50),
                ),
                onPressed: () => _startWithOldWriting(context, ref),
                child: const Text('Aku sudah punya tulisan lama'),
              ),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Sudah punya akun? Masuk'),
              ),
              Text(
                'SELA bukan pengganti bantuan profesional. '
                'Bantuan krisis selalu gratis.',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the home card looks like after a few weeks. Labelled as an example,
/// with invented entries.
class _Example extends StatelessWidget {
  const _Example();

  @override
  Widget build(BuildContext context) {
    final window = ThemeWindow(DateTime.now());
    List<ThemeMark> marks(List<int> daysAgo) => [
      for (final ago in daysAgo)
        ThemeMark(
          journalId: '',
          date: DateUtils.addDaysToDate(window.today, -ago),
        ),
    ];
    // The last three Saturdays, today included when it is one.
    final sinceSaturday = (window.today.weekday - DateTime.saturday) % 7;
    final rows = [
      ('Revisi klien', '7 tulisan', marks(const [1, 3, 6, 10, 13, 17, 20])),
      ('Susah tidur', '5 tulisan', marks(const [1, 2, 8, 11, 17])),
      (
        'Masa SMA',
        '3 tulisan · tiap Sabtu',
        marks([sinceSaturday, sinceSaturday + 7, sinceSaturday + 14]),
      ),
    ];
    return PatternCard(
      children: [
        const PatternHead('Contoh', '4 minggu'),
        for (var i = 0; i < rows.length; i++)
          PatternRow(
            name: rows[i].$1,
            detail: rows[i].$2,
            marks: rows[i].$3,
            window: window,
            hue: ThemeHue.at(i),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in [window.startLabel, 'hari ini'])
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.onDeepFaint,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
