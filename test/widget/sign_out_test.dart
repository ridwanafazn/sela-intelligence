import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/auth/auth_controller.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/auth/sign_out.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/sync_controller.dart';
import 'package:sela/features/journal/sync_service.dart';

class _FakeRemote implements JournalRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSync extends SyncService {
  _FakeSync(this.unsent, {this.sends = false, this.unauthorized = false})
    : super(_FakeRemote(), MemoryJournalStore());

  int unsent;

  /// The sync empties the outbox, as it does with a connection.
  final bool sends;

  /// The server rejects the session, so nothing is sent.
  final bool unauthorized;
  int syncs = 0;

  @override
  Future<int> pendingCount() async => unsent;

  @override
  Future<SyncReport> sync() async {
    syncs++;
    if (sends) {
      unsent = 0;
    }
    return SyncReport(pending: unsent, unauthorized: unauthorized);
  }
}

class _RecordingAuth extends AuthController {
  int logouts = 0;

  @override
  Future<void> logout() async => logouts++;
}

Future<_RecordingAuth> _pump(WidgetTester tester, _FakeSync sync) async {
  final auth = _RecordingAuth();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        syncServiceProvider.overrideWithValue(sync),
        authControllerProvider.overrideWith(() => auth),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: TextButton(
              onPressed: () => confirmSignOut(context, ref),
              child: const Text('Keluar'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Keluar'));
  await tester.pumpAndSettle();
  return auth;
}

void main() {
  testWidgets('asks before signing out when everything is sent', (
    tester,
  ) async {
    final auth = await _pump(tester, _FakeSync(0));

    expect(find.text('Keluar dari akun?'), findsOneWidget);
    expect(auth.logouts, 0);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(auth.logouts, 0);
  });

  testWidgets('warns about unsent entries and keeps them on Batal', (
    tester,
  ) async {
    final auth = await _pump(tester, _FakeSync(3));

    expect(find.text('3 entri belum terkirim'), findsOneWidget);
    expect(find.text('Keluar dan hapus'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(auth.logouts, 0);
  });

  testWidgets('signs out after the person confirms the loss', (tester) async {
    final auth = await _pump(tester, _FakeSync(2));

    await tester.tap(find.text('Keluar dan hapus'));
    await tester.pumpAndSettle();
    expect(auth.logouts, 1);
  });

  testWidgets('sends unsent entries first and then only asks to confirm', (
    tester,
  ) async {
    final sync = _FakeSync(2, sends: true);
    final auth = await _pump(tester, sync);

    expect(sync.syncs, 1);
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    expect(find.textContaining('belum terkirim'), findsNothing);
    expect(auth.logouts, 0);
  });

  testWidgets('an expired session does not sign out behind the dialog', (
    tester,
  ) async {
    final sync = _FakeSync(2, unauthorized: true);
    final auth = await _pump(tester, sync);

    expect(sync.syncs, 1);
    expect(find.text('2 entri belum terkirim'), findsOneWidget);
    expect(auth.logouts, 0);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(auth.logouts, 0);
  });
}
