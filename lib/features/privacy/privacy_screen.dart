import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import 'consent.dart';
import 'privacy_controller.dart';

import 'package:sela/app/theme/app_icons.dart';

class PrivacyCenterScreen extends ConsumerStatefulWidget {
  const PrivacyCenterScreen({super.key});

  @override
  ConsumerState<PrivacyCenterScreen> createState() =>
      _PrivacyCenterScreenState();
}

class _PrivacyCenterScreenState extends ConsumerState<PrivacyCenterScreen> {
  PrivacyController get _controller => ref.read(privacyProvider.notifier);

  Future<void> _save() async {
    final message = await _controller.save();
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _acceptConsents() async {
    final preferences = await askConsent(context, ref);
    if (preferences == null || !mounted) {
      return;
    }
    _controller.consentSaved(preferences);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Konfirmasi legal disimpan.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(privacyProvider);
    final loading = async.isLoading;
    final state = async.value ?? const PrivacyState();
    final preferences = state.preferences;
    final error = state.error;
    final saving = state.saving;
    final needsConsent = preferences != null && !consentCurrent(preferences);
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
                    Text('Privasi', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : error != null
                    ? Center(
                        child: EmptyState(
                          icon: AppIcons.cloudOff,
                          title: 'Tidak bisa memuat privasi',
                          message: error,
                          action: OutlinedButton(
                            onPressed: _controller.reload,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                        children: [
                          Text(
                            'Kendalikan konteks yang dipakai SELA',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Perubahan tidak menghapus jurnal, memory, atau insight yang sudah ada.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                          if (needsConsent) ...[
                            const SizedBox(height: 14),
                            SoftCard(
                              color: AppColors.accentSoft,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        AppIcons.gavel,
                                        color: AppColors.warning,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Konfirmasi legal',
                                        style: theme.textTheme.titleMedium,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Konfirmasi usia dewasa dan persetujuan versi syarat dan privasi diperlukan.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton(
                                    onPressed: saving ? null : _acceptConsents,
                                    child: const Text('Tinjau dan setujui'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          SoftCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Konteks AI',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pilih sumber yang boleh dipakai Companion dan insight.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _ModeOption(
                                  value: 'none',
                                  groupValue: state.mode,
                                  title: 'Tidak ada konteks',
                                  subtitle: 'Companion tetap bisa mengobrol, tetapi tidak memakai jurnal atau memory.',
                                  onChanged: _controller.setMode,
                                ),
                                _ModeOption(
                                  value: 'journals',
                                  groupValue: state.mode,
                                  title: 'Jurnal dan percakapan',
                                  subtitle: 'Companion dan insight memakai jurnal dan percakapan, tanpa memory.',
                                  onChanged: _controller.setMode,
                                ),
                                _ModeOption(
                                  value: 'journals_and_memories',
                                  groupValue: state.mode,
                                  title: 'Jurnal, percakapan, dan memory',
                                  subtitle:
                                      'Konteks paling kaya untuk refleksi.',
                                  onChanged: _controller.setMode,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          SoftCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Ekstraksi memory otomatis',
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Jika dimatikan, SELA tidak membuat memory baru dari jurnal atau chat. Memory lama tetap ada.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: AppColors.muted,
                                              height: 1.45,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Switch.adaptive(
                                  value: state.memoryExtraction,
                                  onChanged: _controller.setMemoryExtraction,
                                ),
                              ],
                            ),
                          ),
                          if (state.themeExtraction != null) ...[
                            const SizedBox(height: 14),
                            SoftCard(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Tema dibaca AI',
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'AI membaca tulisan terbit untuk memberi nama temanya. Saat dinyalakan, paling banyak 30 tulisan terbaru yang belum bertema ikut dibaca. Tidak berjalan jika Konteks AI diatur tanpa konteks. Mematikannya tidak menghapus tema yang sudah ada.',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: AppColors.muted,
                                                height: 1.45,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Switch.adaptive(
                                    value: state.themeExtraction!,
                                    onChanged: _controller.setThemeExtraction,
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (state.trackerContext != null) ...[
                            const SizedBox(height: 14),
                            SoftCard(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Pelacak dibaca AI',
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Mati secara bawaan, karena ini data yang sensitif. Saat dinyalakan, Companion dan insight hanya membaca fakta pelacakmu: jenis, tujuan, jumlah dorongan dan mulai lagi, dan jumlah hari kecuali kamu menyembunyikannya. Catatanmu tidak pernah ikut. Insight memakainya sebagai latar saja, bukan sebagai bukti. Tidak berjalan jika Konteks AI diatur tanpa konteks.',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: AppColors.muted,
                                                height: 1.45,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Switch.adaptive(
                                    value: state.trackerContext!,
                                    onChanged: _controller.setTrackerContext,
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (preferences != null) ...[
                            const SizedBox(height: 14),
                            SoftCard(
                              color: AppColors.surfaceAlt,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        AppIcons.lock,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Consent saat ini',
                                        style: theme.textTheme.titleMedium,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      StatusChip(
                                        label: preferences.adultConfirmed
                                            ? 'Dewasa: ya'
                                            : 'Dewasa: belum',
                                        color: preferences.adultConfirmed
                                            ? AppColors.success
                                            : AppColors.warning,
                                        background:
                                            (preferences.adultConfirmed
                                                    ? AppColors.success
                                                    : AppColors.warning)
                                                .withValues(alpha: 0.12),
                                      ),
                                      StatusChip(
                                        label:
                                            preferences.sensitiveMemoryGranted
                                            ? 'Memory sensitif: aktif'
                                            : 'Memory sensitif: nonaktif',
                                        color:
                                            preferences.sensitiveMemoryGranted
                                            ? AppColors.success
                                            : AppColors.muted,
                                        background:
                                            (preferences.sensitiveMemoryGranted
                                                    ? AppColors.success
                                                    : AppColors.muted)
                                                .withValues(alpha: 0.12),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Versi legal: ${preferences.termsVersion ?? '-'} / ${preferences.privacyVersion ?? '-'}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/memories'),
                            icon: const Icon(AppIcons.brain),
                            label: const Text('Kelola memory dan consent'),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: saving ? null : _save,
                            child: Text(
                              saving ? 'Menyimpan...' : 'Simpan perubahan',
                            ),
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

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.value,
    required this.groupValue,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  final String value;
  final String groupValue;
  final String title;
  final String subtitle;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => onChanged(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                selected ? AppIcons.radioSelected : AppIcons.circle,
                size: 20,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: selected ? AppColors.primary : null),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.muted, height: 1.4),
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
