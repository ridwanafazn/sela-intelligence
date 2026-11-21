import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/memory/memory_graph_screen.dart';
import 'package:sela/features/memory/memory_models.dart';
import 'package:sela/features/memory/memory_repository.dart';

class _FakeMemoryRepository implements MemoryRepository {
  _FakeMemoryRepository() {
    final now = DateTime.utc(2026, 11, 22);
    items = [
      MemoryItem(
        id: 'memory-1',
        content: 'Saya merasa lebih tenang setelah menulis.',
        category: 'Kesehatan',
        sensitivity: 'normal',
        status: 'active',
        confidence: 0.9,
        sourceCount: 2,
        supersedesMemoryId: null,
        lastConfirmedAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      MemoryItem(
        id: 'memory-2',
        content: 'Saya ingin menjaga batas waktu bekerja.',
        category: 'Pekerjaan',
        sensitivity: 'normal',
        status: 'candidate',
        confidence: 0.7,
        sourceCount: 1,
        supersedesMemoryId: null,
        lastConfirmedAt: null,
        createdAt: now,
        updatedAt: now,
      ),
      MemoryItem(
        id: 'memory-3',
        content: 'Saya sedang memikirkan arah karier.',
        category: 'Pekerjaan',
        sensitivity: 'normal',
        status: 'active',
        confidence: 0.8,
        sourceCount: 0,
        supersedesMemoryId: null,
        lastConfirmedAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    details = {
      for (final item in items)
        item.id: MemoryDetail(
          id: item.id,
          content: item.content,
          category: item.category,
          sensitivity: item.sensitivity,
          status: item.status,
          confidence: item.confidence,
          sourceCount: item.sourceCount,
          supersedesMemoryId: null,
          lastConfirmedAt: item.lastConfirmedAt,
          createdAt: item.createdAt,
          updatedAt: item.updatedAt,
          sources: [
            MemorySource(
              id: 'source-${item.id}',
              sourceType: 'journal',
              sourceId: 'journal-1',
              sourceDate: DateTime.utc(2026, 11, 20),
              excerpt: 'Catatan sumber.',
              sourceDeleted: false,
            ),
          ],
          conflictsWith: item.id == 'memory-1' ? const ['memory-2'] : const [],
        ),
    };
  }

  late final List<MemoryItem> items;
  late final Map<String, MemoryDetail> details;

  @override
  Future<MemoryPage> list({
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  }) async {
    return MemoryPage(items: items, nextCursor: null, hasMore: false);
  }

  @override
  Future<MemoryDetail> get(String id) async => details[id]!;

  @override
  Future<MemoryDetail> feedback({
    required String id,
    required String action,
    String? correctedContent,
  }) async {
    return details[id]!;
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<MemoryConsent> consent() async {
    return const MemoryConsent(
      granted: false,
      grantedAt: null,
      revokedAt: null,
      updatedAt: null,
    );
  }

  @override
  Future<MemoryConsent> updateConsent(bool granted) async {
    return MemoryConsent(
      granted: granted,
      grantedAt: granted ? DateTime.now() : null,
      revokedAt: granted ? null : DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}

void main() {
  testWidgets('memory graph renders categories and conflict legend', (
    tester,
  ) async {
    final repository = _FakeMemoryRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [memoryRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: MemoryGraphScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Grafik memory'), findsOneWidget);
    expect(find.text('Kesehatan'), findsOneWidget);
    expect(find.text('Pekerjaan'), findsOneWidget);
    expect(find.text('Konflik (1)'), findsOneWidget);
  });
}
