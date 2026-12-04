import '../../shared/widgets/sela_mark.dart';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/gradient_button.dart';

import 'package:sela/app/theme/app_icons.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const _stops = [
    (
      'Tulis apa adanya',
      'Isi jurnal tidak ditampilkan ke publik dan tidak masuk ke log aplikasi.',
    ),
    (
      'Polanya kelihatan',
      'Setiap insight menunjukkan sumber dan tingkat keyakinan.',
    ),
    (
      'Kamu yang memutuskan',
      'Tafsiran AI bisa kamu benarkan, koreksi, atau tolak.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: AppColors.primary,
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.paddingOf(context).top + 28,
                24,
                28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SelaMark(size: 44, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        'SELA',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          letterSpacing: 4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Sudah banyak menulis. Sekarang lihat polanya.',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'SELA adalah jurnal pribadi yang menghubungkan catatanmu.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.onPrimaryMuted,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                children: [
                  for (var i = 0; i < _stops.length; i++)
                    _Stop(
                      title: _stops[i].$1,
                      body: _stops[i].$2,
                      last: i == _stops.length - 1,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                children: [
                  GradientButton(
                    label: 'Mulai',
                    icon: AppIcons.arrowRight,
                    onPressed: () => context.go('/privacy'),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Sudah punya akun? Masuk'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'SELA bukan pengganti bantuan profesional. '
                    'Bantuan krisis selalu tersedia tanpa biaya.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One station on the thread that runs down the page.
class _Stop extends StatelessWidget {
  const _Stop({required this.title, required this.body, required this.last});

  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 16,
                height: 16,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 4),
                ),
              ),
              if (!last)
                Expanded(child: Container(width: 3, color: AppColors.primary)),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(body, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
