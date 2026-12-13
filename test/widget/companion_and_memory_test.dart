import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_icons.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/features/companion/companion_controller.dart';
import 'package:sela/features/companion/companion_models.dart';
import 'package:sela/features/companion/companion_repository.dart';
import 'package:sela/features/companion/crisis_call.dart';
import 'package:sela/features/companion/companion_screen.dart';
import 'package:sela/features/memory/memory_detail_screen.dart';
import 'package:sela/features/memory/memory_list_screen.dart';
import 'package:sela/features/memory/memory_models.dart';
import 'package:sela/features/memory/memory_repository.dart';

final _now = DateTime.utc(2026, 12, 4, 5);

class _FakeCompanionRepository implements CompanionRepository {
  Completer<SendResult>? pending;
  List<CompanionMessage> history = const [];
  String? replaced;
  String? deleted;

  @override
  Future<void> deleteMessage(String messageId) async {
    deleted = messageId;
    history = const [];
  }

  @override
  Future<List<Conversation>> listConversations({int limit = 20}) async => [
    Conversation(id: 'c1', title: null, createdAt: _now, updatedAt: _now),
  ];

  @override
  Future<List<CompanionMessage>> listMessages(
    String conversationId, {
    int limit = 50,
  }) async => history;

  @override
  Future<SendResult> sendMessage({
    required String conversationId,
    required String content,
    String? idempotencyKey,
    CancelToken? cancel,
    String? replaceFrom,
  }) {
    replaced = replaceFrom;
    pending = Completer<SendResult>();
    cancel?.whenCancel.then((error) {
      if (!pending!.isCompleted) pending!.completeError(error);
    });
    return pending!.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MemoryItem _item(String status) => MemoryItem(
  id: 'm1',
  content: 'Pengguna sering menunda brief baru.',
  category: 'work',
  sensitivity: 'normal',
  status: status,
  confidence: 0.6,
  sourceCount: 1,
  supersedesMemoryId: null,
  lastConfirmedAt: null,
  createdAt: _now,
  updatedAt: _now,
);

class _FakeMemoryRepository implements MemoryRepository {
  String status = 'candidate';
  int listCalls = 0;

  MemoryDetail get _detail {
    final item = _item(status);
    return MemoryDetail(
      id: item.id,
      content: item.content,
      category: item.category,
      sensitivity: item.sensitivity,
      status: item.status,
      confidence: item.confidence,
      sourceCount: item.sourceCount,
      supersedesMemoryId: null,
      lastConfirmedAt: null,
      createdAt: item.createdAt,
      updatedAt: item.updatedAt,
      sources: const [],
      conflictsWith: const [],
    );
  }

  @override
  Future<MemoryPage> list({
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  }) async {
    listCalls++;
    return MemoryPage(
      items: [_item(this.status)],
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<MemoryDetail> get(String id) async => _detail;

  @override
  Future<MemoryDetail> feedback({
    required String id,
    required String action,
    String? correctedContent,
  }) async {
    status = action == 'reject' ? 'rejected' : 'active';
    return _detail;
  }

  @override
  Future<MemoryConsent> consent() async => const MemoryConsent(
    granted: false,
    grantedAt: null,
    revokedAt: null,
    updatedAt: null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeCompanionRepository> _pumpCompanion(
  WidgetTester tester, {
  List<String>? dialled,
  Duration delay = Duration.zero,
}) async {
  final repository = _FakeCompanionRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        companionRepositoryProvider.overrideWithValue(repository),
        companionSendDelayProvider.overrideWithValue(delay),
        if (dialled != null)
          dialProvider.overrideWithValue((number) async {
            dialled.add(number);
            return true;
          }),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const CompanionScreen()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'Kenapa aku menunda?');
  await tester.tap(find.byIcon(AppIcons.arrowUp));
  await tester.pump();
  return repository;
}

String _composerText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

Future<_FakeMemoryRepository> _pumpMemoryDetail(WidgetTester tester) async {
  final repository = _FakeMemoryRepository();
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const MemoryListScreen()),
      GoRoute(
        path: '/memories/:id',
        builder: (_, state) =>
            MemoryDetailScreen(memoryId: state.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [memoryRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Pengguna sering menunda brief baru.'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Konfirmasi'));
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('companion shows the question while the answer is pending', (
    tester,
  ) async {
    final repository = await _pumpCompanion(tester);

    expect(find.text('Mau mulai dari mana?'), findsNothing);
    expect(find.text('Kenapa aku menunda?'), findsOneWidget);
    expect(find.text('SELA · menyiapkan jawaban'), findsOneWidget);
    expect(_composerText(tester), isEmpty);

    repository.pending!.complete(
      SendResult(
        userMessage: CompanionMessage(
          id: 'u1',
          role: 'user',
          content: 'Kenapa aku menunda?',
          createdAt: _now,
        ),
        assistantMessage: CompanionMessage(
          id: 'a1',
          role: 'assistant',
          content: 'Dari catatanmu, ada urutan yang berulang.',
          createdAt: _now,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SELA · menyiapkan jawaban'), findsNothing);
    expect(find.text('Kenapa aku menunda?'), findsOneWidget);
    expect(
      find.textContaining('ada urutan yang berulang', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a long reply with sources opens at its first line', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = await _pumpCompanion(tester);

    final body = List.generate(
      40,
      (i) => 'Baris ${i + 1} dari balasan yang panjang.',
    ).join('\n\n');
    repository.pending!.complete(
      SendResult(
        userMessage: CompanionMessage(
          id: 'u1',
          role: 'user',
          content: 'Kenapa aku menunda?',
          createdAt: _now,
        ),
        assistantMessage: CompanionMessage(
          id: 'a1',
          role: 'assistant',
          content: 'AWAL BALASAN\n\n$body',
          createdAt: _now,
          sources: [
            for (var i = 0; i < 3; i++)
              CompanionSource(
                journalId: 'j$i',
                date: _now,
                title: 'Sumber $i',
                snippet: 'Potongan tulisan $i',
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final top = tester.getTopLeft(
      find.textContaining('AWAL BALASAN', findRichText: true),
    );
    // The first line is on screen, below the header, not scrolled past.
    expect(top.dy, greaterThan(0));
    expect(top.dy, lessThan(800));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scroll.position.pixels, lessThan(scroll.position.maxScrollExtent));
  });

  testWidgets('a stored chat opens at its very end', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    CompanionMessage message(String id, String role, String content) =>
        CompanionMessage(id: id, role: role, content: content, createdAt: _now);
    // Short messages first and a long last reply: the list underestimates its
    // height until the end has been built.
    final long = List.generate(40, (i) => 'Baris ${i + 1}.').join('\n\n');
    final repository = _FakeCompanionRepository()
      ..history = [
        for (var i = 0; i < 12; i++) message('u$i', 'user', 'Pesan $i'),
        message('a', 'assistant', '$long\n\nPENUTUP BALASAN'),
      ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [companionRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CompanionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(
      scroll.position.pixels,
      moreOrLessEquals(scroll.position.maxScrollExtent, epsilon: 1),
    );
    expect(
      find.textContaining('PENUTUP BALASAN', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a short reply still ends up fully in view', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = await _pumpCompanion(tester);

    repository.pending!.complete(
      SendResult(
        userMessage: CompanionMessage(
          id: 'u1',
          role: 'user',
          content: 'Kenapa aku menunda?',
          createdAt: _now,
        ),
        assistantMessage: CompanionMessage(
          id: 'a1',
          role: 'assistant',
          content: 'Balasan pendek saja.',
          createdAt: _now,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Balasan pendek saja', findRichText: true),
      findsOneWidget,
    );
    final bottom = tester
        .getBottomLeft(
          find.textContaining('Balasan pendek saja', findRichText: true),
        )
        .dy;
    expect(bottom, lessThan(800));
  });

  test('only a reply that points to help offers a call', () {
    expect(crisisNumbers('hubungi layanan darurat sekarang: 112 atau 119.'), [
      '112',
      '119',
    ]);
    expect(
      crisisNumbers('SEJIWA: 119 ekstensi 8. Kalau bahaya, **119** atau IGD.'),
      ['119'],
    );
    expect(crisisNumbers('Kamu sudah di halaman 119.'), isEmpty);
    expect(crisisNumbers('Dana darurat Rp 119.000 atau 1.112.'), isEmpty);
  });

  testWidgets('a crisis number in a reply can be tapped to dial', (
    tester,
  ) async {
    final dialled = <String>[];
    final repository = await _pumpCompanion(tester, dialled: dialled);

    repository.pending!.complete(
      SendResult(
        userMessage: CompanionMessage(
          id: 'u1',
          role: 'user',
          content: 'Kenapa aku menunda?',
          createdAt: _now,
        ),
        assistantMessage: CompanionMessage(
          id: 'a1',
          role: 'assistant',
          content: 'Hubungi layanan darurat sekarang: 112 atau 119.',
          createdAt: _now,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Telepon 119'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Telepon 119'));
    await tester.pump();

    expect(find.text('Telepon 112'), findsOneWidget);
    expect(dialled, ['119']);
  });

  testWidgets('stop puts the question back without an error', (tester) async {
    await _pumpCompanion(tester);

    await tester.tap(find.byTooltip('Hentikan'));
    await tester.pumpAndSettle();

    expect(_composerText(tester), 'Kenapa aku menunda?');
    expect(find.text('SELA · menyiapkan jawaban'), findsNothing);
    expect(find.text('Pesan gagal dikirim.'), findsNothing);
    expect(find.byTooltip('Kirim pesan'), findsOneWidget);
  });

  testWidgets('a slip can be taken back before it is sent', (tester) async {
    final repository = await _pumpCompanion(
      tester,
      delay: const Duration(seconds: 3),
    );

    expect(find.text('SELA · menyiapkan jawaban'), findsNothing);
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();

    expect(repository.pending, isNull);
    expect(_composerText(tester), 'Kenapa aku menunda?');
  });

  testWidgets('a message left alone is sent after the wait', (tester) async {
    final repository = await _pumpCompanion(
      tester,
      delay: const Duration(seconds: 3),
    );
    expect(repository.pending, isNull);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();

    expect(repository.pending, isNotNull);
    expect(find.text('Batalkan'), findsNothing);
    expect(find.text('SELA · menyiapkan jawaban'), findsOneWidget);
    repository.pending!.completeError(Exception('end'));
    await tester.pumpAndSettle();
  });

  testWidgets('a message can be edited, then deleted', (tester) async {
    final repository = _FakeCompanionRepository()
      ..history = [
        CompanionMessage(
          id: 'q1',
          role: 'user',
          content: 'Pertanyaan lama',
          createdAt: _now,
        ),
        CompanionMessage(
          id: 'r1',
          role: 'assistant',
          content: 'Jawaban lama',
          createdAt: _now,
        ),
      ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          companionRepositoryProvider.overrideWithValue(repository),
          companionSendDelayProvider.overrideWithValue(Duration.zero),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CompanionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Opsi pesan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    expect(_composerText(tester), 'Pertanyaan lama');
    expect(
      find.text('Mengubah pesan. Pesan sesudahnya akan diganti.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'Pertanyaan baru');
    await tester.tap(find.byIcon(AppIcons.arrowUp));
    await tester.pump();
    await tester.pump();
    expect(repository.replaced, 'q1');
    expect(find.text('Jawaban lama'), findsNothing);

    // No reply: the old exchange is back and the edit is still open.
    await tester.tap(find.byTooltip('Hentikan'));
    await tester.pumpAndSettle();
    expect(find.text('Jawaban lama'), findsOneWidget);
    expect(_composerText(tester), 'Pertanyaan baru');
    await tester.tap(find.byTooltip('Batal mengubah'));
    await tester.pumpAndSettle();
    expect(_composerText(tester), '');

    await tester.tap(find.byTooltip('Opsi pesan').last);
    await tester.pumpAndSettle();
    expect(find.text('Ubah'), findsNothing);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(repository.deleted, 'r1');
    expect(find.text('Jawaban lama'), findsNothing);
  });

  testWidgets('a suggestion fills the composer and sends nothing', (
    tester,
  ) async {
    final repository = _FakeCompanionRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [companionRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CompanionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Temani aku merapikan pikiran.'));
    await tester.pump();

    expect(_composerText(tester), 'Temani aku merapikan pikiran.');
    expect(repository.pending, isNull);
  });

  testWidgets('companion restores the question when sending fails', (
    tester,
  ) async {
    final repository = await _pumpCompanion(tester);

    repository.pending!.completeError(Exception('network'));
    await tester.pumpAndSettle();

    expect(find.text('Pesan gagal dikirim.'), findsOneWidget);
    expect(find.text('SELA · menyiapkan jawaban'), findsNothing);
    expect(find.text('Mau mulai dari mana?'), findsOneWidget);
    expect(_composerText(tester), 'Kenapa aku menunda?');
  });

  testWidgets('memory list refreshes after confirming via the back button', (
    tester,
  ) async {
    final repository = await _pumpMemoryDetail(tester);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(repository.listCalls, 2);
    // Filter chip plus the updated card.
    expect(find.text('Aktif'), findsNWidgets(2));
  });

  testWidgets('memory list refreshes after confirming via system back', (
    tester,
  ) async {
    final repository = await _pumpMemoryDetail(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi'), findsNothing);
    expect(repository.listCalls, 2);
    expect(find.text('Aktif'), findsNWidgets(2));
  });
}
