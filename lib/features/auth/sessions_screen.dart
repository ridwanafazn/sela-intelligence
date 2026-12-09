import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/auth/auth_models.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/status_chip.dart';

import 'package:sela/app/theme/app_icons.dart';

class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  List<AuthSession> _sessions = const [];
  bool _loading = true;
  bool _working = false;
  String? _error;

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
      final sessions = await ref.read(authRepositoryProvider).listSessions();
      if (mounted) {
        setState(() => _sessions = sessions);
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa memuat sesi.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _revoke(AuthSession session) async {
    setState(() => _working = true);
    try {
      await ref.read(authRepositoryProvider).revokeSession(session.id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _working = false);
      }
    }
  }

  Future<void> _revokeOthers() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari sesi lain?'),
        content: const Text('Semua sesi selain perangkat ini akan diakhiri.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Akhiri'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    setState(() => _working = true);
    try {
      await ref.read(authRepositoryProvider).revokeOtherSessions();
      await _load();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted) {
        setState(() => _working = false);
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
                    Text(
                      'Sesi dan perangkat',
                      style: theme.textTheme.titleLarge,
                    ),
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
                          title: 'Tidak bisa memuat sesi',
                          message: _error!,
                          action: OutlinedButton(
                            onPressed: _load,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
                        children: [
                          Text(
                            'Perangkat yang masuk',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Cabut sesi yang tidak kamu kenali. Mengubah password juga mengakhiri semua sesi.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (final session in _sessions)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SoftCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        StatusChip(
                                          label: session.current
                                              ? 'Perangkat ini'
                                              : session.active
                                              ? 'Aktif'
                                              : 'Berakhir',
                                          color: session.current
                                              ? AppColors.primary
                                              : session.active
                                              ? AppColors.success
                                              : AppColors.muted,
                                          background:
                                              (session.current
                                                      ? AppColors.primary
                                                      : session.active
                                                      ? AppColors.success
                                                      : AppColors.muted)
                                                  .withValues(alpha: 0.12),
                                          icon: session.current
                                              ? AppIcons.phone
                                              : AppIcons.devices,
                                        ),
                                        const Spacer(),
                                        if (!session.current && session.active)
                                          TextButton(
                                            onPressed: _working
                                                ? null
                                                : () => _revoke(session),
                                            child: const Text('Cabut'),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Dibuat ${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(session.createdAt)}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    if (session.lastUsedAt != null)
                                      Text(
                                        'Terakhir dipakai ${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(session.lastUsedAt!)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: AppColors.muted),
                                      ),
                                    Text(
                                      'Kedaluwarsa ${DateFormat('d MMM yyyy', 'id_ID').format(session.expiresAt)}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _working ? null : _revokeOthers,
                            icon: const Icon(AppIcons.logout, size: 18),
                            label: const Text('Keluar dari semua sesi lain'),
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
