import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/config/app_config.dart';
import '../../core/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final me = auth.me;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: me == null
          ? const Center(child: Text('Profil tidak tersedia.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        _initial(me.profile.displayName, me.user.email),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            me.profile.displayName?.trim().isNotEmpty == true
                                ? me.profile.displayName!
                                : 'Tanpa nama',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            me.user.email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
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
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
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
                          ? 'Lokal'
                          : AppConfig.environmentLabel,
                    ),
                    _InfoRow(
                      icon: Icons.tune,
                      label: 'Environment',
                      value: AppConfig.environmentLabel,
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
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).logout(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar'),
                ),
                const SizedBox(height: 10),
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
    );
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
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.outline),
          const SizedBox(width: 10),
          Text(label, style: theme.textTheme.bodyMedium),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
