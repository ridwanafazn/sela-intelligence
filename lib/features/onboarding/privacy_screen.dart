import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/page_frame.dart';
import '../../shared/widgets/soft_card.dart';

import 'package:sela/app/theme/app_icons.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: PageFrame(
            maxWidth: 560,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _BackButton(onPressed: () => context.go('/welcome')),
                    const SizedBox(width: 10),
                    Text(
                      'Privasi dan AI',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text.rich(
                  TextSpan(
                    style: theme.textTheme.displaySmall,
                    children: [
                      const TextSpan(text: 'Sebelum mulai,\nini yang perlu '),
                      TextSpan(
                        text: 'Anda tahu',
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: AppColors.accent,
                        ),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'SELA memakai jurnal sebagai konteks pribadi. Anda tetap memegang kendali.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 24),
                const _PrivacyCard(
                  icon: AppIcons.lock,
                  title: 'Jurnal adalah milik Anda',
                  body:
                      'Jurnal disimpan di server SELA, bukan di perangkat ini. '
                      'Isi jurnal tidak ditampilkan ke publik dan tidak dimasukkan ke log aplikasi.',
                  tint: AppColors.primaryContainer,
                ),
                const SizedBox(height: 12),
                const _PrivacyCard(
                  icon: AppIcons.sparkle,
                  title: 'Bagaimana AI memakai konteks',
                  body:
                      'Companion dan insight memakai jurnal, pesan, dan memory yang Anda izinkan. '
                      'AI dapat salah. Insight adalah interpretasi, bukan fakta atau diagnosis.',
                  tint: AppColors.violetSoft,
                ),
                const SizedBox(height: 12),
                const _PrivacyCard(
                  icon: AppIcons.heart,
                  title: 'Bantuan krisis',
                  body:
                      'Jika Anda dalam bahaya atau berpikir menyakiti diri, resource krisis '
                      'selalu tersedia tanpa biaya. SELA bukan pengganti bantuan profesional.',
                  tint: AppColors.accentSoft,
                ),
                const SizedBox(height: 12),
                const _PrivacyCard(
                  icon: AppIcons.tune,
                  title: 'Kontrol Anda',
                  body:
                      'Anda dapat meninjau, mengoreksi, dan menghapus memory. '
                      'Anda juga dapat menghapus akun beserta seluruh data Anda.',
                  tint: AppColors.surfaceVariant,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _accepted,
                        activeColor: AppColors.primary,
                        onChanged: (value) =>
                            setState(() => _accepted = value ?? false),
                      ),
                      Expanded(
                        child: Text(
                          'Saya mengerti dan ingin melanjutkan',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GradientButton(
                  label: 'Lanjut ke pendaftaran',
                  icon: AppIcons.arrowRight,
                  gradient: AppColors.primaryGradient,
                  foregroundColor: Colors.white,
                  onPressed: _accepted ? () => context.go('/register') : null,
                ),
                const SizedBox(height: 6),
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Sudah punya akun? Masuk'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onPressed,
        child: Ink(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            boxShadow: AppColors.cardShadow,
          ),
          child: const Icon(AppIcons.arrowBack, size: 20),
        ),
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard({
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 19, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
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
                    height: 1.55,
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
