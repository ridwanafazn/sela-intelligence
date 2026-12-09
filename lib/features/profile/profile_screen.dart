import '../../shared/widgets/page_header.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/export/export_download.dart';
import '../../core/providers.dart';
import '../../shared/widgets/soft_card.dart';
import '../auth/sign_out.dart';
import 'account_models.dart';
import 'account_repository.dart';
import '../security/app_lock.dart';
import '../security/daily_reminder.dart';
import '../security/habit_actions.dart';
import '../trackers/tracker_controller.dart';
import '../updates/app_update.dart';
import '../updates/update_sheet.dart';

import 'package:sela/app/theme/app_icons.dart';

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
    // Hanya build web yang bisa menyimpan berkas; jangan minta server menyusun
    // ekspor yang tidak bisa diunduh.
    if (!kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ekspor ke file belum tersedia di perangkat ini.'),
        ),
      );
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
        ).showSnackBar(const SnackBar(content: Text('Ekspor data diunduh.')));
      }
    } on UnsupportedError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ekspor ke file belum tersedia di perangkat ini.'),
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
                    'Masukkan token dari email verifikasi yang kami kirim ke emailmu.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: tokenController,
                    decoration: const InputDecoration(
                      labelText: 'Token verifikasi',
                      prefixIcon: Icon(AppIcons.key),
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
    final reminder = ref.watch(dailyReminderProvider).value;
    final lockOn = ref.watch(appLockProvider.select((lock) => lock.enabled));

    return Scaffold(
      body: me == null
          ? const SafeArea(child: Center(child: Text('Profil tidak tersedia.')))
          : Column(
              children: [
                const PageHeader(title: 'Profil'),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      4,
                      18,
                      MediaQuery.paddingOf(context).bottom + 16,
                    ),
                    children: [
                      _Identity(
                        name: me.profile.displayName?.trim().isNotEmpty == true
                            ? me.profile.displayName!
                            : 'Tanpa nama',
                        initial: _initial(
                          me.profile.displayName,
                          me.user.email,
                        ),
                        email: me.user.email,
                        verified: me.user.emailVerified,
                      ),
                      if (!me.user.emailVerified) ...[
                        const SizedBox(height: 14),
                        SoftCard(
                          color: AppColors.skyTint,
                          child: Row(
                            children: [
                              const Icon(
                                AppIcons.mailUnread,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Verifikasi email untuk mengamankan akunmu.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.primaryDeep,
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
                      const SizedBox(height: 14),
                      _Section(
                        title: 'Preferensi',
                        children: [
                          _InfoRow(
                            icon: AppIcons.translate,
                            label: 'Bahasa',
                            value: _languageLabel(me.profile.language),
                            onTap: _editProfile,
                          ),
                          _InfoRow(
                            icon: AppIcons.schedule,
                            label: 'Zona waktu',
                            value: me.profile.timezone,
                            onTap: _editProfile,
                          ),
                          _InfoRow(
                            icon: AppIcons.chat,
                            label: 'Gaya komunikasi',
                            value: _styleLabel(me.profile.communicationStyle),
                            onTap: _editProfile,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _Section(
                        title: 'Kebiasaan dan keamanan',
                        children: [
                          _InfoRow(
                            icon: AppIcons.notification,
                            label: 'Pengingat harian',
                            value: reminder?.format(context) ?? 'Mati',
                            onTap: () => editDailyReminder(context, ref),
                          ),
                          _InfoRow(
                            icon: AppIcons.lock,
                            label: 'Kunci aplikasi',
                            value: lockOn ? 'Aktif' : 'Mati',
                            onTap: () => editAppLock(context, ref),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _Section(
                        title: 'Ruang refleksimu',
                        children: [
                          _InfoRow(
                            icon: AppIcons.search,
                            label: 'Cari',
                            onTap: () => _push('/search'),
                          ),
                          _InfoRow(
                            icon: AppIcons.brain,
                            label: 'Memory',
                            onTap: () => _push('/memories'),
                          ),
                          // A server from before trackers: no row, no error.
                          if (ref.watch(
                                trackersProvider.select(
                                  (list) => list.value?.supported,
                                ),
                              ) !=
                              false)
                            _InfoRow(
                              icon: AppIcons.tracker,
                              label: 'Pelacak kebiasaan',
                              onTap: () => _push('/trackers'),
                            ),
                          _InfoRow(
                            icon: AppIcons.shield,
                            label: 'Privasi',
                            onTap: () => _push('/privacy-center'),
                          ),
                          _InfoRow(
                            icon: AppIcons.devices,
                            label: 'Sesi dan perangkat',
                            onTap: () => _push('/sessions'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _Section(
                        title: 'Data dan paket',
                        children: [
                          _InfoRow(
                            icon: AppIcons.medal,
                            label: 'Paket',
                            value: _entitlementLabel(),
                          ),
                          _InfoRow(
                            icon: AppIcons.download,
                            label: 'Export data',
                            value: _exporting ? 'Menyiapkan...' : 'Unduh JSON',
                            onTap: _exporting ? null : _export,
                          ),
                          _InfoRow(
                            icon: AppIcons.policy,
                            label: 'Privasi dan penghapusan',
                            onTap: () => _push('/legal'),
                          ),
                        ],
                      ),
                      ..._appSection(),
                      const SizedBox(height: 12),
                      SoftCard(
                        onTap: () => confirmSignOut(context, ref),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              AppIcons.logout,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 12),
                            Text('Keluar', style: theme.textTheme.titleMedium),
                            const Spacer(),
                            const Icon(
                              AppIcons.chevronRight,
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
                          AppIcons.delete,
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
              ],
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

  /// Sideloaded Android builds update themselves from the GitHub release.
  List<Widget> _appSection() {
    final build = ref.watch(appBuildProvider).value;
    if (build == null) return const [];
    final latest = ref.watch(latestReleaseProvider).value;
    final newer = latest != null && isNewer(latest.version, build.version);
    final download = ref.watch(updateDownloadProvider);
    final String value;
    if (download?.phase == DownloadPhase.ready) {
      value = 'Siap dipasang';
    } else if (download?.phase == DownloadPhase.running) {
      final progress = download!.progress;
      value = progress == null
          ? 'Mengunduh...'
          : 'Mengunduh ${(progress * 100).round()}%';
    } else if (newer) {
      value = 'Versi ${latest.version} tersedia';
    } else {
      value = 'Versi ${build.version}';
    }
    return [
      const SizedBox(height: 12),
      _Section(
        title: 'Aplikasi',
        children: [
          _InfoRow(
            icon: AppIcons.history,
            label: 'Pembaruan aplikasi',
            value: value,
            onTap: () => showUpdateSheet(context, build),
          ),
        ],
      ),
    ];
  }
}

/// Who is signed in.
class _Identity extends StatelessWidget {
  const _Identity({
    required this.name,
    required this.initial,
    required this.email,
    required this.verified,
  });

  final String name;
  final String initial;
  final String email;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.deep,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.primary,
            child: Text(
              initial,
              style: text.titleLarge?.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(color: Colors.white),
                ),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: AppColors.onDeepMuted),
                ),
                Text(
                  verified ? 'Email terverifikasi' : 'Email belum diverifikasi',
                  style: text.labelSmall?.copyWith(
                    color: AppColors.onDeepMuted,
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
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(color: AppColors.muted),
          ),
        ),
        SoftCard(
          padding: const EdgeInsets.all(12),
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
    this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;

  /// A current setting. Rows that only lead somewhere have none.
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          if (value == null)
            const SizedBox.shrink()
          else ...[
            const SizedBox(width: 12),
            // Expanded, not Flexible: the chevron stays at the right edge.
            Expanded(
              child: Text(
                value!,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              AppIcons.chevronRight,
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
