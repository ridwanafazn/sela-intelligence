import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/page_frame.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _requesting = false;
  bool _confirming = false;
  bool _requested = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Masukkan email yang valid.');
      return;
    }
    setState(() {
      _requesting = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email);
      if (mounted) {
        setState(() => _requested = true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _requesting = false);
      }
    }
  }

  Future<void> _confirm() async {
    final token = _tokenController.text.trim();
    final password = _passwordController.text;
    if (token.isEmpty || password.length < 8) {
      setState(() {
        _error = 'Isi token dan password minimal 8 karakter.';
      });
      return;
    }
    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .confirmPasswordReset(token: token, newPassword: password);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diubah. Silakan masuk kembali.'),
        ),
      );
      context.go('/login');
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _confirming = false);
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
                      icon: Icons.arrow_back,
                      tooltip: 'Kembali',
                      onPressed: () => context.go('/login'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageFrame(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pulihkan akses',
                        style: theme.textTheme.displaySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _requested
                            ? 'Masukkan token dari email dan password baru.'
                            : 'Kami akan mengirim token pemulihan ke emailmu.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SoftCard(
                        child: Column(
                          children: [
                            TextField(
                              controller: _emailController,
                              enabled: !_requested,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.mail_outline),
                              ),
                            ),
                            if (_requested) ...[
                              const SizedBox(height: 14),
                              TextField(
                                controller: _tokenController,
                                decoration: const InputDecoration(
                                  labelText: 'Token pemulihan',
                                  prefixIcon: Icon(Icons.key_outlined),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _passwordController,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Password baru',
                                  prefixIcon: Icon(Icons.lock_outline),
                                ),
                              ),
                            ],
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
                              label: _requested
                                  ? 'Simpan password'
                                  : 'Kirim token',
                              icon: _requested
                                  ? Icons.check
                                  : Icons.send_outlined,
                              loading: _requesting || _confirming,
                              gradient: AppColors.primaryGradient,
                              foregroundColor: Colors.white,
                              onPressed: _requesting || _confirming
                                  ? null
                                  : (_requested ? _confirm : _request),
                            ),
                            if (_requested)
                              TextButton(
                                onPressed: _requesting ? null : _request,
                                child: const Text('Kirim ulang token'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Di lingkungan pengembangan, token dapat dilihat dari outbox email backend.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
