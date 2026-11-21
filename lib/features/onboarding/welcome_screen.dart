import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/page_frame.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_orb.dart';

import 'package:sela/app/theme/app_icons.dart';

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
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 26),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: AppColors.primaryGlow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 34,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.white, AppColors.ice],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Text(
                            'SELA',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              letterSpacing: 3,
                            ),
                          ),
                          const Spacer(),
                          const SoftOrb(
                            size: 38,
                            colors: [AppColors.ice, AppColors.sky],
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      Text.rich(
                        TextSpan(
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                            fontSize: 32,
                            height: 1.16,
                          ),
                          children: [
                            const TextSpan(text: 'Ruang tenang\n'),
                            TextSpan(
                              text: 'untuk memahami diri.',
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: AppColors.ice,
                                fontSize: 32,
                                height: 1.16,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tulis apa yang terjadi. Kenali pola yang berulang. '
                        'Ambil keputusan dengan lebih jernih.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const _ValueCard(
                  icon: AppIcons.lock,
                  title: 'Jurnal yang privat',
                  body: 'Isi jurnal tidak ditampilkan ke publik dan tidak masuk ke log aplikasi.',
                  tint: AppColors.skyTint,
                ),
                const SizedBox(height: 12),
                const _ValueCard(
                  icon: AppIcons.chat,
                  title: 'Companion yang mengingat konteks',
                  body: 'Companion memakai jurnal dan memory yang Anda izinkan, bukan obrolan generik.',
                  tint: AppColors.violetTint,
                ),
                const SizedBox(height: 12),
                const _ValueCard(
                  icon: AppIcons.insights,
                  title: 'Insight dengan bukti',
                  body: 'Setiap insight menunjukkan sumber dan tingkat keyakinan. Anda bisa menolaknya.',
                  tint: AppColors.mintTint,
                ),
                const SizedBox(height: 30),
                GradientButton(
                  label: 'Mulai',
                  icon: AppIcons.arrowRight,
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
      color: tint,
      shadow: false,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, size: 21, color: AppColors.primary),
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
