import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/page_frame.dart';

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
      appBar: AppBar(title: const Text('Privasi dan AI')),
      body: SafeArea(
        child: PageFrame(
          maxWidth: 560,
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sebelum mulai, ini yang perlu Anda tahu.',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              const _Section(
                title: 'Jurnal adalah milik Anda',
                body:
                    'Jurnal disimpan di server SELA, bukan di perangkat ini. '
                    'Isi jurnal tidak ditampilkan ke publik dan tidak dimasukkan ke log aplikasi.',
              ),
              const _Section(
                title: 'Bagaimana AI memakai konteks',
                body:
                    'Companion dan insight memakai jurnal, pesan, dan memory yang Anda izinkan. '
                    'AI dapat salah. Insight adalah interpretasi, bukan fakta atau diagnosis.',
              ),
              const _Section(
                title: 'Bantuan krisis',
                body:
                    'Jika Anda dalam bahaya atau berpikir menyakiti diri, resource krisis '
                    'selalu tersedia tanpa biaya. SELA bukan pengganti bantuan profesional.',
              ),
              const _Section(
                title: 'Kontrol Anda',
                body:
                    'Anda dapat meninjau, mengoreksi, dan menghapus memory. '
                    'Anda juga dapat menghapus akun beserta seluruh data Anda.',
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _accepted,
                onChanged: (value) =>
                    setState(() => _accepted = value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Saya mengerti dan ingin melanjutkan'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _accepted ? () => context.go('/register') : null,
                child: const Text('Lanjut ke pendaftaran'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Sudah punya akun? Masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.muted,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
