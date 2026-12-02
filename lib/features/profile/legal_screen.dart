import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';

import 'package:sela/app/theme/app_icons.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                      icon: AppIcons.arrowBack,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Privasi dan penghapusan',
                      style: theme.textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                  children: [
                    SoftCard(
                      color: AppColors.accentSoft,
                      shadow: false,
                      child: Text(
                        'Draf beta. Dokumen final menunggu review legal sebelum publik.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _Section(
                      title: 'Data yang disimpan',
                      body:
                          'SELA menyimpan akun, profil, jurnal, percakapan, memory, insight, analisis jurnal, consent, dan metadata penggunaan AI. '
                          'Kata sandi disimpan sebagai hash. Token sesi dan token verifikasi disimpan sebagai hash.',
                    ),
                    _Section(
                      title: 'Penggunaan AI',
                      body:
                          'Isi jurnal dan percakapan hanya dikirim ke provider AI yang dikonfigurasi untuk fitur yang kamu minta. '
                          'Kamu dapat mematikan konteks AI atau ekstraksi memory dari Pusat Privasi.',
                    ),
                    _Section(
                      title: 'Penyimpanan lokal',
                      body:
                          'Di Android, salinan jurnal untuk mode offline disimpan dalam database terenkripsi. Kunci database disimpan di secure storage perangkat. '
                          'Data lokal dihapus saat logout dan setelah penghapusan akun.',
                    ),
                    _Section(
                      title: 'Ekspor data',
                      body: 'Kamu dapat mengunduh salinan data dalam format JSON. Ekspor tidak menyertakan password hash, refresh-token hash, atau token autentikasi.',
                    ),
                    _Section(
                      title: 'Penghapusan akun',
                      body:
                          'Penghapusan akun menonaktifkan akun dan menjadwalkan purge data. Jurnal, percakapan, memory, insight, analisis, sesi, dan data lokal perangkat akan dihapus. '
                          'Tindakan ini tidak dapat dibatalkan.',
                    ),
                    _Section(
                      title: 'Kontak',
                      body: 'Tambahkan alamat dukungan dan kebijakan privasi final sebelum publik.',
                    ),
                  ],
                ),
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
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            body,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.muted,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
