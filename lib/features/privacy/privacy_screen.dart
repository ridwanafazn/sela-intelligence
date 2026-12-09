import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';
import '../profile/account_models.dart';
import '../journal/journal_revision.dart';
import '../profile/account_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

class PrivacyCenterScreen extends ConsumerStatefulWidget {
  const PrivacyCenterScreen({super.key});

  @override
  ConsumerState<PrivacyCenterScreen> createState() =>
      _PrivacyCenterScreenState();
}

class _PrivacyCenterScreenState extends ConsumerState<PrivacyCenterScreen> {
  static const _termsVersion = '2026-11-21';
  static const _privacyVersion = '2026-11-21';

  PrivacyPreferences? _preferences;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _mode = 'journals_and_memories';
  bool _memoryExtraction = true;

  /// Null on a server without themes, which hides the switch.
  bool? _themeExtraction;

  /// Null on a server without trackers, which hides the switch.
  bool? _trackerContext;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final preferences = await ref.read(accountRepositoryProvider).privacy();
      if (!mounted) {
        return;
      }
      setState(() {
        _preferences = preferences;
        _mode = preferences.aiContextMode;
        _memoryExtraction = preferences.memoryExtractionEnabled;
        _themeExtraction = preferences.themeExtractionEnabled;
        _trackerContext = preferences.trackerContextEnabled;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa memuat pengaturan privasi.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final preferences = await ref
          .read(accountRepositoryProvider)
          .updatePrivacy(
            aiContextMode: _mode,
            memoryExtractionEnabled: _memoryExtraction,
            themeExtractionEnabled: _themeExtraction,
            trackerContextEnabled: _trackerContext,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _preferences = preferences;
        _mode = preferences.aiContextMode;
        _memoryExtraction = preferences.memoryExtractionEnabled;
        _themeExtraction = preferences.themeExtractionEnabled;
        _trackerContext = preferences.trackerContextEnabled;
      });
      // The home card shows or hides its theme question from these.
      ref.read(journalRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan privasi disimpan.')),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _acceptConsents() async {
    var adult = false;
    String? localError;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Konfirmasi dewasa dan legal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SELA ditujukan untuk pengguna dewasa. Konfirmasi ini diperlukan sebelum fitur personal dan ekspor dipakai.',
              ),
              const SizedBox(height: 14),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: adult,
                onChanged: (value) =>
                    setDialogState(() => adult = value ?? false),
                title: const Text('Aku berusia 18 tahun atau lebih'),
              ),
              const SizedBox(height: 6),
              Text(
                'Versi syarat: $_termsVersion\nVersi privasi: $_privacyVersion',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              if (localError != null) ...[
                const SizedBox(height: 8),
                Text(
                  localError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (!adult) {
                  setDialogState(
                    () => localError = 'Konfirmasi usia wajib dicentang.',
                  );
                  return;
                }
                Navigator.pop(context, true);
              },
              child: const Text('Setujui'),
            ),
          ],
        ),
      ),
    );
    if (accepted != true) {
      return;
    }
    setState(() => _saving = true);
    try {
      final preferences = await ref
          .read(accountRepositoryProvider)
          .acceptConsents(
            adultConfirmed: true,
            termsVersion: _termsVersion,
            privacyVersion: _privacyVersion,
          );
      if (mounted) {
        setState(() => _preferences = preferences);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Konfirmasi legal disimpan.')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preferences = _preferences;
    final needsConsent =
        preferences != null &&
        (!preferences.adultConfirmed ||
            preferences.termsVersion != _termsVersion ||
            preferences.privacyVersion != _privacyVersion);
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
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: EmptyState(
                          icon: AppIcons.cloudOff,
                          title: 'Tidak bisa memuat privasi',
                          message: _error!,
                          action: OutlinedButton(
                            onPressed: _load,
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
                                    onPressed: _saving ? null : _acceptConsents,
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
                                  groupValue: _mode,
                                  title: 'Tidak ada konteks',
                                  subtitle: 'Companion tetap bisa mengobrol, tetapi tidak memakai jurnal atau memory.',
                                  onChanged: (value) =>
                                      setState(() => _mode = value),
                                ),
                                _ModeOption(
                                  value: 'journals',
                                  groupValue: _mode,
                                  title: 'Jurnal dan percakapan',
                                  subtitle: 'Companion dan insight memakai jurnal dan percakapan, tanpa memory.',
                                  onChanged: (value) =>
                                      setState(() => _mode = value),
                                ),
                                _ModeOption(
                                  value: 'journals_and_memories',
                                  groupValue: _mode,
                                  title: 'Jurnal, percakapan, dan memory',
                                  subtitle:
                                      'Konteks paling kaya untuk refleksi.',
                                  onChanged: (value) =>
                                      setState(() => _mode = value),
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
                                  value: _memoryExtraction,
                                  onChanged: (value) =>
                                      setState(() => _memoryExtraction = value),
                                ),
                              ],
                            ),
                          ),
                          if (_themeExtraction != null) ...[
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
                                    value: _themeExtraction!,
                                    onChanged: (value) => setState(
                                      () => _themeExtraction = value,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_trackerContext != null) ...[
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
                                          'Mati secara bawaan, karena ini data yang sensitif. Saat dinyalakan, AI hanya membaca fakta pelacakmu: jenis, tujuan, jumlah dorongan dan mulai lagi, dan jumlah hari kecuali kamu menyembunyikannya. Catatanmu tidak pernah ikut. Tidak berjalan jika Konteks AI diatur tanpa konteks.',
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
                                    value: _trackerContext!,
                                    onChanged: (value) =>
                                        setState(() => _trackerContext = value),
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
                            onPressed: _saving ? null : _save,
                            child: Text(
                              _saving ? 'Menyimpan...' : 'Simpan perubahan',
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
