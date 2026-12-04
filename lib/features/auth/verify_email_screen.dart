import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/page_frame.dart';
import '../../shared/widgets/soft_card.dart';

import 'package:sela/app/theme/app_icons.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _tokenController = TextEditingController();
  bool _verifying = false;
  bool _resending = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty || _verifying) {
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).confirmEmailToken(token);
      if (!mounted) {
        return;
      }
      setState(() => _info = 'Email berhasil diverifikasi.');
      final auth = ref.read(authControllerProvider);
      if (auth.status == AuthStatus.authenticated) {
        context.go('/journal');
      } else {
        context.go('/login');
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Token belum bisa diverifikasi.');
      }
    } finally {
      if (mounted) {
        setState(() => _verifying = false);
      }
    }
  }

  Future<void> _resend() async {
    if (_resending) {
      return;
    }
    setState(() {
      _resending = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).resendVerification();
      if (mounted) {
        setState(() => _info = 'Email verifikasi dikirim ulang.');
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Email verifikasi belum terkirim.');
      }
    } finally {
      if (mounted) {
        setState(() => _resending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = ref.watch(authControllerProvider);
    final email = auth.me?.user.email;
    final authenticated = auth.status == AuthStatus.authenticated;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: PageFrame(
            maxWidth: 440,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (!authenticated)
                      _BackButton(onPressed: () => context.go('/login'))
                    else
                      const SizedBox(width: 48),
                    const SizedBox(width: 10),
                    Text(
                      'Verifikasi email',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text('Satu langkah lagi.', style: theme.textTheme.displaySmall),
                const SizedBox(height: 10),
                Text(
                  email == null || email.isEmpty
                      ? 'Masukkan token dari email verifikasi SELA.'
                      : 'Masukkan token yang dikirim ke $email.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                    height: 1.55,
                  ),
                ),
                if (authenticated) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Selama email belum terverifikasi, jurnal dan fitur AI tetap terkunci.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _tokenController,
                        autofocus: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _verify(),
                        decoration: const InputDecoration(
                          labelText: 'Token verifikasi',
                          hintText: 'Tempel token dari email',
                        ),
                      ),
                      const SizedBox(height: 14),
                      GradientButton(
                        label: _verifying ? 'Memverifikasi...' : 'Verifikasi',
                        onPressed: _verifying ? null : _verify,
                      ),
                      if (authenticated) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _resending ? null : _resend,
                          child: Text(
                            _resending
                                ? 'Mengirim ulang...'
                                : 'Kirim ulang email verifikasi',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ],
                if (_info != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _info!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],
                const Spacer(),
                if (authenticated)
                  TextButton.icon(
                    onPressed: () async {
                      await ref.read(authControllerProvider.notifier).logout();
                      if (context.mounted) {
                        context.go('/welcome');
                      }
                    },
                    icon: const Icon(AppIcons.logout, size: 18),
                    label: const Text('Keluar'),
                  )
                else
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Kembali ke masuk'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Kembali',
      onPressed: onPressed,
      icon: const Icon(AppIcons.arrowBack),
    );
  }
}
