import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_controller.dart';
import '../core/providers.dart';
import '../features/journal/sync_controller.dart';
import '../features/security/app_lock.dart';
import '../features/security/daily_reminder.dart';
import '../features/security/lock_gate.dart';
import 'app_frame.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class SelaApp extends ConsumerStatefulWidget {
  const SelaApp({super.key});

  @override
  ConsumerState<SelaApp> createState() => _SelaAppState();
}

class _SelaAppState extends ConsumerState<SelaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_bootstrap);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final auth = ref.read(authControllerProvider.notifier);
    await auth.initialize();
    if (ref.read(authControllerProvider).status == AuthStatus.authenticated) {
      await ref.read(syncControllerProvider.notifier).initialize();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(authControllerProvider).status == AuthStatus.authenticated) {
      unawaited(ref.read(syncControllerProvider.notifier).syncNow());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.authenticated &&
          previous?.status != AuthStatus.authenticated) {
        unawaited(ref.read(syncControllerProvider.notifier).initialize());
      }
      if (next.status == AuthStatus.unauthenticated &&
          previous?.status == AuthStatus.authenticated) {
        ref.read(syncControllerProvider.notifier).reset();
        ref.invalidate(appLockProvider);
        ref.invalidate(dailyReminderProvider);
      }
      // The server refuses sync until the email is verified, so the error from
      // that first attempt stays on screen unless sync runs again.
      if (previous?.me?.user.emailVerified == false &&
          next.me?.user.emailVerified == true) {
        unawaited(ref.read(syncControllerProvider.notifier).syncNow());
      }
    });

    return MaterialApp.router(
      title: 'SELA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: ref.watch(routerProvider),
      builder: (_, child) => AppFrame(child: LockGate(child: child!)),
    );
  }
}
