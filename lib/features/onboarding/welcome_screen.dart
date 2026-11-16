import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/page_frame.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: PageFrame(
          maxWidth: 520,
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.clay,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'SELA',
                    style: theme.textTheme.displaySmall?.copyWith(
                      letterSpacing: 3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              Text(
                'Ruang tenang untuk memahami diri.',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Tulis apa yang terjadi. Kenali pola yang berulang. '
                'Ambil keputusan dengan lebih jernih.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.muted,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 40),
              const _ValueRow(
                icon: Icons.lock_outline,
                title: 'Jurnal yang privat',
                body: 'Isi jurnal tidak ditampilkan ke publik dan tidak masuk ke log aplikasi.',
              ),
              const SizedBox(height: 20),
              const _ValueRow(
                icon: Icons.forum_outlined,
                title: 'Companion yang mengingat konteks',
                body: 'Companion memakai jurnal dan memory yang Anda izinkan, bukan obrolan generik.',
              ),
              const SizedBox(height: 20),
              const _ValueRow(
                icon: Icons.insights_outlined,
                title: 'Insight dengan bukti',
                body: 'Setiap insight menunjukkan sumber dan tingkat keyakinan. Anda bisa menolaknya.',
              ),
              const SizedBox(height: 40),
              FilledButton(
                onPressed: () => context.go('/privacy'),
                child: const Text('Mulai'),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Sudah punya akun? Masuk'),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'SELA bukan pengganti bantuan profesional. '
                'Resource krisis selalu tersedia tanpa biaya.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
