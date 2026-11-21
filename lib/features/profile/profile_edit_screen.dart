import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';

import 'package:sela/app/theme/app_icons.dart';

class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _timezoneController;
  late String _language;
  late String _style;
  bool _saving = false;
  String? _error;

  static const _styles = {
    'adaptive': 'Adaptif',
    'gentle': 'Lembut',
    'direct': 'Langsung',
    'balanced': 'Seimbang',
  };

  @override
  void initState() {
    super.initState();
    final me = ref.read(authControllerProvider).me;
    _nameController = TextEditingController(
      text: me?.profile.displayName ?? '',
    );
    _timezoneController = TextEditingController(
      text: me?.profile.timezone ?? 'Asia/Jakarta',
    );
    _language = me?.profile.language ?? 'id';
    _style = me?.profile.communicationStyle ?? 'adaptive';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _timezoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final timezone = _timezoneController.text.trim();
    if (timezone.isEmpty) {
      setState(() => _error = 'Zona waktu tidak boleh kosong.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            displayName: _nameController.text,
            language: _language,
            timezone: timezone,
            communicationStyle: _style,
          );
      if (mounted) {
        context.pop(true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa menyimpan profil.');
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
                    Text('Edit profil', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                  children: [
                    Text(
                      'Preferensi yang membuat SELA lebih terasa seperti kamu.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SoftCard(
                      child: Column(
                        children: [
                          TextField(
                            controller: _nameController,
                            maxLength: 100,
                            decoration: const InputDecoration(
                              labelText: 'Nama tampilan',
                              prefixIcon: Icon(AppIcons.personSelected),
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _language,
                            decoration: const InputDecoration(
                              labelText: 'Bahasa',
                              prefixIcon: Icon(AppIcons.translate),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'id',
                                child: Text('Indonesia'),
                              ),
                              DropdownMenuItem(
                                value: 'en',
                                child: Text('English'),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _language = value ?? 'id'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _timezoneController,
                            decoration: const InputDecoration(
                              labelText: 'Zona waktu',
                              hintText: 'Asia/Jakarta',
                              prefixIcon: Icon(AppIcons.schedule),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _style,
                            decoration: const InputDecoration(
                              labelText: 'Gaya komunikasi',
                              prefixIcon: Icon(AppIcons.chat),
                            ),
                            items: [
                              for (final entry in _styles.entries)
                                DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _style = value ?? 'adaptive'),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: theme.colorScheme.error,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          GradientButton(
                            label: 'Simpan profil',
                            icon: AppIcons.check,
                            loading: _saving,
                            gradient: AppColors.primaryGradient,
                            foregroundColor: Colors.white,
                            onPressed: _saving ? null : _save,
                          ),
                        ],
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
