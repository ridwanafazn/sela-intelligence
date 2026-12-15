import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_icons.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/auth/auth_controller.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/trackers/tracker_controller.dart';
import 'package:sela/features/trackers/tracker_create_screen.dart';
import 'package:sela/features/trackers/tracker_detail_screen.dart';
import 'package:sela/features/trackers/tracker_list_screen.dart';
import 'package:sela/features/trackers/tracker_models.dart';
import 'package:sela/features/trackers/tracker_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_tracker_repository.dart';

class _SignedIn extends AuthController {
  @override
  AuthState build() => AuthState.authenticated(fakeMe());
}

Tracker _tracker({
  String id = 't1',
  TrackerKind kind = TrackerKind.smoking,
  TrackerGoal goal = TrackerGoal.quit,
  double days = 12.5,
  bool showDays = true,
}) {
  final start = DateTime.now().toUtc().subtract(
    Duration(minutes: (days * 24 * 60).round()),
  );
  return Tracker(
    id: id,
    kind: kind,
    name: null,
    goal: goal,
    showDays: showDays,
    startedAt: start,
    archivedAt: null,
    summary: TrackerSummary(
      currentRunStartedAt: goal == TrackerGoal.quit ? start : null,
      longestRunDays: goal == TrackerGoal.quit ? days.floor() : null,
      totalDays: days.floor(),
    ),
  );
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required FakeTrackerRepository repo,
  MemoryDeviceStore? device,
  String start = '/trackers',
}) async {
  tester.view.physicalSize = const Size(390, 1500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(path: '/trackers', builder: (_, _) => const TrackerListScreen()),
      GoRoute(
        path: '/trackers/new',
        builder: (_, _) => const TrackerCreateScreen(),
      ),
      GoRoute(
        path: '/trackers/:id',
        builder: (_, state) =>
            TrackerDetailScreen(trackerId: state.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_SignedIn.new),
        trackerRepositoryProvider.overrideWithValue(repo),
        deviceStoreProvider.overrideWithValue(device ?? MemoryDeviceStore()),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

void main() {
  test('elapsed time leaves out the parts that are zero', () {
    final from = DateTime.utc(2026, 1, 1, 8);
    expect(
      elapsedText(from, DateTime.utc(2026, 1, 13, 13, 30)),
      '12 hari 5 jam 30 menit',
    );
    expect(elapsedText(from, DateTime.utc(2026, 1, 1, 8, 4)), '4 menit');
    expect(
      elapsedText(from, DateTime.utc(2026, 1, 2, 8)),
      '1 hari 0 jam 0 menit',
    );
  });

  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('the list shows a tracker with a plain day count', (
    tester,
  ) async {
    await _pump(tester, repo: FakeTrackerRepository(trackers: [_tracker()]));

    expect(find.text('Rokok'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^12 hari \d+ jam \d+ menit$')),
      findsOneWidget,
    );
    expect(find.textContaining('lencana'), findsNothing);
  });

  testWidgets('a tracker can hide its count', (tester) async {
    await _pump(
      tester,
      repo: FakeTrackerRepository(trackers: [_tracker(showDays: false)]),
    );

    expect(find.text('Rokok'), findsOneWidget);
    expect(find.textContaining('12 hari'), findsNothing);
  });

  testWidgets('with no tracker the list invites a first one', (tester) async {
    await _pump(tester, repo: FakeTrackerRepository());

    expect(find.text('Belum ada pelacak'), findsOneWidget);
    expect(find.text('Buat pelacak'), findsWidgets);
  });

  testWidgets('a server without trackers says so plainly', (tester) async {
    await _pump(tester, repo: FakeTrackerRepository(supported: false));

    expect(find.text('Belum tersedia'), findsOneWidget);
  });

  testWidgets('a game starts as a tracker to reduce', (tester) async {
    final repo = FakeTrackerRepository();
    await _pump(tester, repo: repo, start: '/trackers/new');

    await tester.tap(find.text('Game'));
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(repo.trackers, hasLength(1));
    expect(repo.trackers.single.kind, TrackerKind.gaming);
    expect(repo.trackers.single.goal, TrackerGoal.reduce);
    // It lands on the new tracker.
    expect(find.text('Ada dorongan'), findsOneWidget);
  });

  testWidgets('"Lainnya" needs a name', (tester) async {
    final repo = FakeTrackerRepository();
    await _pump(tester, repo: repo, start: '/trackers/new');

    await tester.tap(find.text('Lainnya'));
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Beri nama pelacak ini.'), findsOneWidget);
    expect(repo.trackers, isEmpty);
  });

  testWidgets('no kind chosen asks for one', (tester) async {
    final repo = FakeTrackerRepository();
    await _pump(tester, repo: repo, start: '/trackers/new');

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih dulu yang ingin kamu lacak.'), findsOneWidget);
    expect(repo.trackers, isEmpty);
  });

  testWidgets('an urge is sent and shown in the history', (tester) async {
    final repo = FakeTrackerRepository(trackers: [_tracker()]);
    await _pump(tester, repo: repo, start: '/trackers/t1');

    await tester.tap(find.text('Ada dorongan'));
    await tester.pumpAndSettle();

    expect(repo.received, hasLength(1));
    expect(find.text('Tercatat.'), findsOneWidget);
    expect(find.text('Dorongan'), findsOneWidget);
  });

  testWidgets('an urge without a connection waits on the phone, then is sent', (
    tester,
  ) async {
    final repo = FakeTrackerRepository(trackers: [_tracker()]);
    final device = MemoryDeviceStore();
    final container = await _pump(
      tester,
      repo: repo,
      device: device,
      start: '/trackers/t1',
    );

    repo.offline = true;
    await tester.tap(find.text('Ada dorongan'));
    await tester.pump();
    // The note lasts a few seconds, so it is read before the screen settles.
    expect(find.textContaining('Tersimpan di HP'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(repo.received, isEmpty);
    expect(device.values[DeviceStore.trackerPendingKey], isNotNull);
    expect(find.textContaining('menunggu koneksi'), findsWidgets);

    repo.offline = false;
    await container.read(trackersProvider.notifier).refresh();
    await tester.pumpAndSettle();

    expect(repo.received, hasLength(1));
    expect(device.values[DeviceStore.trackerPendingKey], isNull);
  });

  testWidgets('a slip without a connection restarts the count at once', (
    tester,
  ) async {
    final repo = FakeTrackerRepository(trackers: [_tracker()]);
    final container = await _pump(tester, repo: repo, start: '/trackers/t1');
    final now = DateTime.now().toUtc();
    expect(
      container.read(trackersProvider).value!.find('t1', now)!.runDays(now),
      12,
    );

    repo.offline = true;
    await tester.tap(find.byIcon(AppIcons.restart).first);
    await tester.pumpAndSettle();
    expect(find.text('Mulai lagi?'), findsOneWidget);
    await tester.tap(_inSheet('Mulai lagi'));
    await tester.pumpAndSettle();

    final shown = container.read(trackersProvider).value!.find('t1', now)!;
    expect(shown.runDays(now), 0);
    // The old record is not lost.
    expect(shown.longestDays(now), 12);
    expect(shown.summary.slipCount, 1);
  });

  testWidgets('an event the server will never take is dropped, not kept', (
    tester,
  ) async {
    final device = MemoryDeviceStore({
      DeviceStore.trackerPendingKey:
          '[{"id":"e9","tracker_id":"ghost","kind":"urge",'
          '"occurred_at":"2026-12-09T10:00:00Z"}]',
    });
    final repo = FakeTrackerRepository(trackers: [_tracker()]);
    await _pump(tester, repo: repo, device: device);

    expect(repo.received, isEmpty);
    expect(device.values[DeviceStore.trackerPendingKey], isNull);
  });

  testWidgets('care is asked for before stopping alcohol', (tester) async {
    final repo = FakeTrackerRepository(
      trackers: [_tracker(kind: TrackerKind.alcohol)],
    );
    await _pump(tester, repo: repo, start: '/trackers/t1');

    expect(find.textContaining('bisa berbahaya'), findsOneWidget);
  });

  testWidgets('only the drugs tracker names the BNN call center', (
    tester,
  ) async {
    final repo = FakeTrackerRepository(
      trackers: [_tracker(kind: TrackerKind.substances)],
    );
    await _pump(tester, repo: repo, start: '/trackers/t1');
    expect(find.textContaining('BNN (184)'), findsOneWidget);
  });

  testWidgets('alcohol does not name the BNN call center', (tester) async {
    final repo = FakeTrackerRepository(
      trackers: [_tracker(kind: TrackerKind.alcohol)],
    );
    await _pump(tester, repo: repo, start: '/trackers/t1');
    expect(find.textContaining('BNN'), findsNothing);
  });

  testWidgets('deleting asks first and takes the history with it', (
    tester,
  ) async {
    final repo = FakeTrackerRepository(trackers: [_tracker()]);
    await _pump(tester, repo: repo);

    await tester.tap(find.text('Rokok'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lainnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pelacak ini?'), findsOneWidget);
    expect(repo.trackers, hasLength(1));

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Hapus'),
      ),
    );
    await tester.pumpAndSettle();

    expect(repo.trackers, isEmpty);
    expect(find.text('Belum ada pelacak'), findsOneWidget);
  });
}
