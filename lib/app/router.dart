import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_controller.dart';
import '../core/providers.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/sessions_screen.dart';
import '../features/auth/verify_email_screen.dart';
import '../features/companion/companion_screen.dart';
import '../features/insights/insight_detail_screen.dart';
import '../features/insights/insight_schedule_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/journal/journal_analysis_screen.dart';
import '../features/journal/journal_calendar_screen.dart';
import '../features/journal/journal_detail_screen.dart';
import '../features/journal/journal_editor_screen.dart';
import '../features/journal/journal_list_screen.dart';
import '../features/journal/journal_models.dart';
import '../features/journal/journal_paste_screen.dart';
import '../features/memory/memory_detail_screen.dart';
import '../features/memory/memory_graph_screen.dart';
import '../features/memory/memory_list_screen.dart';
import '../features/onboarding/privacy_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/privacy/privacy_screen.dart';
import '../features/profile/legal_screen.dart';
import '../features/profile/profile_edit_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/search/search_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/themes/theme_detail_screen.dart';
import '../features/steps/steps_screen.dart';
import '../features/timeline/timeline_screen.dart';
import '../features/trackers/tracker_create_screen.dart';
import '../features/trackers/tracker_detail_screen.dart';
import '../features/trackers/tracker_list_screen.dart';
import 'splash_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final status = ValueNotifier<AuthStatus>(
    ref.read(authControllerProvider).status,
  );
  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    if (status.value != next.status) {
      status.value = next.status;
    }
  });

  final splashDone = ref.read(splashDoneProvider);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: Listenable.merge([status, splashDone]),
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      const authLocations = {
        '/welcome',
        '/privacy',
        '/login',
        '/register',
        '/forgot-password',
        '/verify-email',
      };

      if (auth.status == AuthStatus.loading || !splashDone.value) {
        return location == '/splash' ? null : '/splash';
      }

      if (auth.status == AuthStatus.unauthenticated) {
        if (authLocations.contains(location)) {
          return null;
        }
        return '/welcome';
      }

      final emailVerified = auth.me?.user.emailVerified ?? false;
      if (!emailVerified) {
        return location == '/verify-email' ? null : '/verify-email';
      }

      if (location == '/splash' || authLocations.contains(location)) {
        return '/journal';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/privacy', builder: (_, _) => const PrivacyScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/verify-email',
        builder: (_, _) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const ProfileEditScreen(),
      ),
      GoRoute(
        path: '/memories',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const MemoryListScreen(),
      ),
      GoRoute(
        path: '/memories/graph',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const MemoryGraphScreen(),
      ),
      GoRoute(
        path: '/memories/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            MemoryDetailScreen(memoryId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/privacy-center',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PrivacyCenterScreen(),
      ),
      GoRoute(
        path: '/sessions',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const SessionsScreen(),
      ),
      GoRoute(
        path: '/legal',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const LegalScreen(),
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const SearchScreen(),
      ),
      GoRoute(
        path: '/steps',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const StepsScreen(),
      ),
      GoRoute(
        path: '/timeline',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const TimelineScreen(),
      ),
      GoRoute(
        path: '/insights/schedule',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const InsightScheduleScreen(),
      ),
      GoRoute(
        path: '/insights/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            InsightDetailScreen(insightId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/journal/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => JournalEditorScreen(
          templateId: state.uri.queryParameters['template'],
        ),
      ),
      GoRoute(
        path: '/journal/paste',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const JournalPasteScreen(),
      ),
      GoRoute(
        path: '/themes/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ThemeDetailScreen(
          themeId: state.pathParameters['id'] ?? '',
          colour: int.tryParse(state.uri.queryParameters['color'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/trackers',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const TrackerListScreen(),
      ),
      GoRoute(
        path: '/trackers/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const TrackerCreateScreen(),
      ),
      GoRoute(
        path: '/trackers/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            TrackerDetailScreen(trackerId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/journal/calendar',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const JournalCalendarScreen(),
      ),
      GoRoute(
        path: '/journal/:id/analysis',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            JournalAnalysisScreen(journalId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/journal/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          return JournalEditorScreen(
            entryId: state.pathParameters['id'],
            entry: extra is JournalEntry ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/journal/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            JournalDetailScreen(entryId: state.pathParameters['id'] ?? ''),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HomeShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/journal',
                builder: (_, _) => const JournalListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                builder: (_, _) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/companion',
                builder: (_, _) => const CompanionScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    status.dispose();
    router.dispose();
  });
  return router;
});
