import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/config/app_config.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/soft_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final me = auth.me;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          bottom: false,
          child: me == null
              ? const Center(child: Text('Profil tidak tersedia.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
                  children: [
                    Row(
                      children: [
                        Text('Profil', style: theme.textTheme.headlineMedium),
                        const Spacer(),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Aktif',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SoftCard(
                      padding: const EdgeInsets.all(20),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFF9E2D2), Color(0xFFEDE8FA)],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.primaryContainer,
                                  AppColors.lavenderSoft,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _initial(me.profile.displayName, me.user.email),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: AppColors.primaryDeep,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  me.profile.displayName?.trim().isNotEmpty ==
                                          true
                                      ? me.profile.displayName!
                                      : 'Tanpa nama',
                                  style: theme.textTheme.titleLarge,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  me.user.email,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Ruang refleksi pribadi',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    _Section(
                      title: 'Preferensi',
                      children: [
                        _InfoRow(
                          icon: Icons.translate,
                          label: 'Bahasa',
                          value: _languageLabel(me.profile.language),
                        ),
                        _InfoRow(
                          icon: Icons.schedule,
                          label: 'Zona waktu',
                          value: me.profile.timezone,
                        ),
                        _InfoRow(
                          icon: Icons.forum_outlined,
                          label: 'Gaya komunikasi',
                          value: _styleLabel(me.profile.communicationStyle),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      title: 'Privasi',
                      children: [
                        _InfoRow(
                          icon: Icons.shield_outlined,
                          label: 'Data jurnal',
                          value: 'Server SELA',
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(4, 6, 4, 0),
                          child: Text(
                            'Isi jurnal tidak ditampilkan ke publik dan tidak masuk ke log aplikasi. '
                            'Anda dapat menghapus akun beserta seluruh data.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      title: 'Pengembangan',
                      children: [
                        _InfoRow(
                          icon: Icons.dns_outlined,
                          label: 'API',
                          value: AppConfig.isDevelopment
                              ? 'localhost'
                              : 'Cloud Run',
                        ),
                        _InfoRow(
                          icon: Icons.tune,
                          label: 'Environment',
                          value: _environmentLabel(),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                          child: Text(
                            AppConfig.apiBaseUrl,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(4, 6, 4, 0),
                          child: Text(
                            'Fase 1 · fondasi aplikasi. Jangan gunakan data jurnal asli di lingkungan ini.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SoftCard(
                      onTap: () =>
                          ref.read(authControllerProvider.notifier).logout(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.logout, color: AppColors.primary),
                          const SizedBox(width: 12),
                          Text('Keluar', style: theme.textTheme.titleMedium),
                          const Spacer(),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: AppColors.outline,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () => _confirmDelete(context, ref),
                      icon: Icon(
                        Icons.delete_forever,
                        color: theme.colorScheme.error,
                      ),
                      label: Text(
                        'Hapus akun',
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  String _environmentLabel() {
    return switch (AppConfig.environment) {
      AppEnvironment.development => 'Lokal',
      AppEnvironment.staging => 'Staging',
      AppEnvironment.production => 'Produksi',
    };
  }

  String _languageLabel(String value) {
    return switch (value) {
      'id' => 'Indonesia',
      'en' => 'English',
      _ => value,
    };
  }

  String _styleLabel(String value) {
    return switch (value) {
      'supportive' => 'Suportif',
      'adaptive' => 'Adaptif',
      'direct' => 'Langsung',
      'reflective' => 'Reflektif',
      _ => value,
    };
  }

  String _initial(String? displayName, String email) {
    final source = (displayName?.trim().isNotEmpty == true)
        ? displayName!.trim()
        : email.trim();
    return source.isEmpty ? '?' : source.substring(0, 1).toUpperCase();
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final passwordController = TextEditingController();
    final confirmationController = TextEditingController();
    String? localError;

    final password = await showDialog<String>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Hapus akun?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Semua jurnal, percakapan, memory, dan insight akan dihapus. Tindakan ini tidak bisa dibatalkan.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmationController,
                    decoration: const InputDecoration(
                      labelText: 'Ketik DELETE',
                    ),
                  ),
                  if (localError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      localError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    if (passwordController.text.isEmpty ||
                        confirmationController.text != 'DELETE') {
                      setState(
                        () => localError =
                            'Isi password dan ketik DELETE untuk konfirmasi.',
                      );
                      return;
                    }
                    Navigator.of(context).pop(passwordController.text);
                  },
                  child: const Text('Hapus akun'),
                ),
              ],
            );
          },
        );
      },
    );

    passwordController.dispose();
    confirmationController.dispose();

    if (password == null) {
      return;
    }

    try {
      await ref.read(authControllerProvider.notifier).deleteAccount(password);
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak bisa menghapus akun.')),
        );
      }
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(color: AppColors.muted),
          ),
        ),
        SoftCard(
          padding: const EdgeInsets.all(16),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Text(label, style: theme.textTheme.bodyMedium),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
