import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/splash_screen.dart';
import '../../app/theme/app_colors.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/providers.dart';
import '../../shared/widgets/sela_mark.dart';
import 'app_lock.dart';
import 'pin_pad.dart';

/// Covers a signed-in app until the PIN is entered. The pages underneath stay
/// alive, so an unfinished entry is still there afterwards.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(appLockProvider.notifier);
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      lock.leftApp();
    } else if (state == AppLifecycleState.resumed) {
      lock.returned();
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn =
        ref.watch(authControllerProvider.select((auth) => auth.status)) ==
        AuthStatus.authenticated;
    final lock = ref.watch(appLockProvider);
    return ValueListenableBuilder(
      valueListenable: ref.watch(splashDoneProvider),
      // The splash shows nothing private, so it plays before the PIN is asked.
      builder: (context, splashDone, _) => _gate(
        lock,
        covered: splashDone && signedIn && (!lock.ready || lock.locked),
      ),
    );
  }

  Widget _gate(AppLockState lock, {required bool covered}) {
    if (covered) {
      // The keyboard must not keep typing into a hidden page.
      FocusManager.instance.primaryFocus?.unfocus();
    }
    return Stack(
      children: [
        ExcludeFocus(
          excluding: covered,
          child: TickerMode(
            enabled: !covered,
            child: Offstage(offstage: covered, child: widget.child),
          ),
        ),
        if (covered)
          Positioned.fill(
            child: Material(
              color: AppColors.background,
              child: lock.ready ? const _LockScreen() : null,
            ),
          ),
      ],
    );
  }
}

class _LockScreen extends ConsumerStatefulWidget {
  const _LockScreen();

  @override
  ConsumerState<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<_LockScreen> {
  bool _wrong = false;
  bool _forgot = false;
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _try(String pin) async {
    final ok = await ref.read(appLockProvider.notifier).unlock(pin);
    if (!ok && mounted) setState(() => _wrong = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wait = ref.watch(appLockProvider).waitUntil;
    final seconds = wait == null
        ? 0
        : (wait.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    final waiting = seconds > 0;
    _tick?.cancel();
    if (waiting) {
      _tick = Timer(const Duration(seconds: 1), () {
        if (mounted) setState(() {});
      });
    }
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: _forgot
                ? _forgotPanel(theme)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SelaMark(size: 56),
                      const SizedBox(height: 18),
                      Text('Masukkan PIN', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        waiting
                            ? 'Terlalu banyak percobaan. Tunggu $seconds detik.'
                            : _wrong
                            ? 'PIN salah. Coba lagi.'
                            : 'Jurnalmu terkunci.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _wrong || waiting ? AppColors.error : null,
                        ),
                      ),
                      const SizedBox(height: 24),
                      PinPad(onDone: _try, enabled: !waiting),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => setState(() => _forgot = true),
                        child: const Text('Lupa PIN?'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _forgotPanel(ThemeData theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Lupa PIN?', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        Text(
          'Satu-satunya cara adalah keluar dari akun, lalu masuk lagi dengan '
          'password. Draf yang belum tersinkron di HP ini akan hilang. Jurnal '
          'yang sudah tersinkron tetap ada di akunmu.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          child: const Text('Keluar dari akun'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _forgot = false),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}
