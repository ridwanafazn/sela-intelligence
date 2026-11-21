import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/config/app_config.dart';
import '../../core/export/export_download.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/status_chip.dart';
import 'account_models.dart';
import 'account_repository.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Entitlement? _entitlement;
  bool _loadingEntitlement = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadEntitlement);
  }

  Future<void> _loadEntitlement() async {
    try {
      final entitlement = await ref
          .read(accountRepositoryProvider)
          .entitlement();
      if (mounted) {
        setState(() => _entitlement = entitlement);
      }
    } on ApiException {
      // The plan card is optional; keep the rest of the profile usable.
    } catch (_) {
      // Ignore optional entitlement failures.
    } finally {
      if (mounted) {
        setState(() => _loadingEntitlement = false);
      }
    }
  }

  Future<void> _export() async {
    if (_exporting) {
      return;
    }
    setState(() => _exporting = true);
    try {
      final json = await ref.read(accountRepositoryProvider).exportData();
      final stamp = DateFormat('yyyyMMdd-HHmmss')
          .format(DateTime.now().toUtc());
      await downloadExportFile('sela-export-$stamp.json', json);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Export data diunduh.')));
      }
    } on UnsupportedError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Export file tersedia di build web. Di perangkat, fitur ini akan memakai file picker.',
            ),
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak bisa mengekspor data.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _showVerificationDialog() async {
    final tokenController = TextEditingController();
    String? localError;
    bool sending = false;
    bool verifying = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> resend() async {
              setDialogState(() => sending = true);
              try {
                await ref
                    .read(authControllerProvider.notifier)
                    .resendVerification();
                if (dialogContext.mounted) {
                  setDialogState(() => localError = null);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Email verifikasi dikirim.')),
                  );
                }
              } on ApiException catch (error) {
                if (dialogContext.mounted) {
                  setDialogState(() => localError = error.userMessage);
                }
              } finally {
                if (dialogContext.mounted) {
                  setDialogState(() => sending = false);
                }
              }
            }

            Future<void> verify() async {
              final token = tokenController.text.trim();
              if (token.isEmpty) {
                setDialogState(() => localError = 'Masukkan token verifikasi.');
                return;
              }
              setDialogState(() {
                verifying = true;
                localError = null;
              });
              try {
                await ref
                    .read(authControllerProvider.notifier)
                    .verifyEmail(token);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('Email berhasil diverifikasi.'),
                    ),
                  );
                }
              } on ApiException catch (error) {
                if (dialogContext.mounted) {
                  setDialogState(() => localError = error.userMessage);
                }
              } finally {
                if (dialogContext.mounted) {
                  setDialogState(() => verifying = false);
                }
              }
            }

            return AlertDialog(
              title: const Text('Verifikasi email'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Masukkan token dari email verifikasi. Di staging lokal, token tersedia di outbox email backend.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: tokenController,
                    decoration: const InputDecoration(
                      labelText: 'Token verifikasi',
                      prefixIcon: Icon(Icons.key_outlined),
                    ),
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
                  onPressed: sending ? null : resend,
                  child: Text(sending ? 'Mengirim...' : 'Kirim ulang'),
                ),
                FilledButton(
                  onPressed: verifying ? null : verify,
                  child: Text(verifying ? 'Memverifikasi...' : 'Verifikasi'),
                ),
              ],
            );
          },
        );
      },
    );
    tokenController.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                                StatusChip(
                                  label: me.user.emailVerified
                                      ? 'Email terverifikasi'
                                      : 'Email belum diverifikasi',
                                  color: me.user.emailVerified
                                      ? AppColors.success
                                      : AppColors.warning,
                                  background:
                                      (me.user.emailVerified
                                              ? AppColors.success
                                              : AppColors.warning)
                                          .withValues(alpha: 0.12),
                                  icon: me.user.emailVerified
                                      ? Icons.verified_outlined
                                      : Icons.error_outline,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!me.user.emailVerified) ...[
                      const SizedBox(height: 14),
                      SoftCard(
                        color: AppColors.claySoft,
                        shadow: false,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.mark_email_unread_outlined,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Verifikasi email untuk mengamankan akunmu.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  height: 1.4,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _showVerificationDialog,
                              child: const Text('Verifikasi'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _Section(
                      title: 'Preferensi',
                      children: [
                        _InfoRow(
                          icon: Icons.translate,
                          label: 'Bahasa',
                          value: _languageLabel(me.profile.language),
                          onTap: () => _editProfile(),
                        ),
                        _InfoRow(
                          icon: Icons.schedule,
                          label: 'Zona waktu',
                          value: me.profile.timezone,
                          onTap: () => _editProfile(),
                        ),
                        _InfoRow(
                          icon: Icons.forum_outlined,
                          label: 'Gaya komunikasi',
                          value: _styleLabel(me.profile.communicationStyle),
                          onTap: () => _editProfile(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      title: 'Ruang refleksimu',
                      children: [
                        _InfoRow(
                          icon: Icons.search,
                          label: 'Cari',
                          value: 'Jurnal, memory, insight',
                          onTap: () => _push('/search'),
                        ),
                        _InfoRow(
                          icon: Icons.psychology_outlined,
                          label: 'Memory',
                          value: 'Tinjau dan koreksi',
                          onTap: () => _push('/memories'),
                        ),
                        _InfoRow(
                          icon: Icons.shield_outlined,
                          label: 'Privasi',
                          value: 'Konteks AI dan consent',
                          onTap: () => _push('/privacy-center'),
                        ),
                        _InfoRow(
                          icon: Icons.devices_outlined,
                          label: 'Sesi & perangkat',
                          value: 'Kelola akses',
                          onTap: () => _push('/sessions'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      title: 'Data & paket',
                      children: [
                        _InfoRow(
                          icon: Icons.workspace_premium_outlined,
                          label: 'Paket',
                          value: _entitlementLabel(),
                        ),
                        _InfoRow(
                          icon: Icons.download_outlined,
                          label: 'Export data',
                          value: _exporting ? 'Menyiapkan...' : 'Unduh JSON',
                          onTap: _exporting ? null : _export,
                        ),
                        _InfoRow(
                          icon: Icons.policy_outlined,
                          label: 'Privasi & penghapusan',
                          value: 'Kebijakan beta',
                          onTap: () => _push('/legal'),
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
                            'Fase 2 - core MVP mobile. Gunakan data sintetis di lingkungan ini.',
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

  Future<void> _editProfile() async {
    final changed = await context.push<bool>('/profile/edit');
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profil diperbarui.')));
    }
  }

  Future<void> _push(String location) async {
    await context.push(location);
  }

  String _entitlementLabel() {
    if (_loadingEntitlement) {
      return 'Memuat...';
    }
    final entitlement = _entitlement;
    if (entitlement == null) {
      return 'Tidak tersedia';
    }
    if (entitlement.isPremium) {
      return 'Premium';
    }
    return 'Gratis';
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
      'adaptive' => 'Adaptif',
      'gentle' => 'Lembut',
      'direct' => 'Langsung',
      'balanced' => 'Seimbang',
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
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Padding(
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
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: AppColors.outline,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) {
      return row;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: row,
    );
  }
}
