import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/features/memory/memory_detail_screen.dart';
import 'package:sela/features/memory/memory_models.dart';
import 'package:sela/features/memory/memory_repository.dart';

final _now = DateTime.utc(2026, 12, 8, 5);

MemoryDetail _memory(String id, String status, {String? supersedes}) =>
    MemoryDetail(
      id: id,
      content: id == 'm1' ? 'Pengguna suka kopi.' : 'Pengguna suka teh.',
      category: 'routine',
      sensitivity: 'normal',
      status: status,
      confidence: 0.6,
      sourceCount: 1,
      supersedesMemoryId: supersedes,
      lastConfirmedAt: null,
      createdAt: _now,
      updatedAt: _now,
      sources: const [],
      conflictsWith: const [],
    );

/// Like the server: a correction creates a new record with a new id.
class _CorrectingRepository implements MemoryRepository {
  final feedbackIds = <String>[];

  @override
  Future<MemoryDetail> get(String id) async => _memory(id, 'candidate');

  @override
  Future<MemoryDetail> feedback({
    required String id,
    required String action,
    String? correctedContent,
  }) async {
    feedbackIds.add(id);
    if (action == 'correct') {
      return _memory('m2', 'active', supersedes: id);
    }
    return _memory(id, action == 'reject' ? 'rejected' : 'active');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('after Koreksi, Tolak acts on the corrected record', (
    tester,
  ) async {
    final repository = _CorrectingRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [memoryRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const MemoryDetailScreen(memoryId: 'm1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Koreksi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Pengguna suka teh.');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Pengguna suka teh.'), findsOneWidget);

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();

    expect(repository.feedbackIds, ['m1', 'm2']);
  });
}
