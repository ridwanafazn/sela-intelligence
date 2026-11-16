import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/page_frame.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_orb.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: PageFrame(
            maxWidth: 540,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.clay,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Text(
                      'SELA',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        letterSpacing: 2.5,
                      ),
                    ),
                    const Spacer(),
                    const SoftOrb(
                      size: 42,
                      colors: [AppColors.lavender, AppColors.peach],
                    ),
                  ],
                ),
                const SizedBox(height: 34),
                Text.rich(
                  TextSpan(
                    style: theme.textTheme.displaySmall,
                    children: [
                      const TextSpan(text: 'Ruang tenang untuk\n'),
                      TextSpan(
                        text: 'memahami diri',
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: AppColors.clay,
                        ),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Tulis apa yang terjadi. Kenali pola yang berulang. '
                  'Ambil keputusan dengan lebih jernih.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.muted,
                    height: 1.65,
                  ),
                ),
                const SizedBox(height: 30),
                const _ValueCard(
                  icon: Icons.lock_outline,
                  title: 'Jurnal yang privat',
                  body: 'Isi jurnal tidak ditampilkan ke publik dan tidak masuk ke log aplikasi.',
                  tint: AppColors.primaryContainer,
                ),
                const SizedBox(height: 12),
                const _ValueCard(
                  icon: Icons.forum_outlined,
                  title: 'Companion yang mengingat konteks',
                  body: 'Companion memakai jurnal dan memory yang Anda izinkan, bukan obrolan generik.',
                  tint: AppColors.lavenderSoft,
                ),
                const SizedBox(height: 12),
                const _ValueCard(
                  icon: Icons.insights_outlined,
                  title: 'Insight dengan bukti',
                  body: 'Setiap insight menunjukkan sumber dan tingkat keyakinan. Anda bisa menolaknya.',
                  tint: AppColors.claySoft,
                ),
                const SizedBox(height: 30),
                GradientButton(
                  label: 'Mulai',
                  icon: Icons.arrow_forward_rounded,
                  gradient: AppColors.primaryGradient,
                  foregroundColor: Colors.white,
                  onPressed: () => context.go('/privacy'),
                ),
                const SizedBox(height: 6),
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Sudah punya akun? Masuk'),
                  ),
                ),
                const SizedBox(height: 10),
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
      ),
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.tint,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      border: true,
      shadow: false,
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
