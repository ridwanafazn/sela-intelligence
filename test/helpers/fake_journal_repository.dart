// ignore_for_file: prefer_initializing_formals

import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';

JournalEntry fakeJournal({
  String id = 'journal-1',
  String? title = 'Catatan pagi',
  String content = 'Hari ini saya merasa tenang.',
  String status = 'draft',
  int version = 1,
}) {
  final now = DateTime.utc(2026, 11, 16, 10);
  return JournalEntry(
    id: id,
    title: title,
    content: content,
    entryDate: '2026-11-16',
    status: status,
    version: version,
    createdAt: now,
    updatedAt: now,
  );
}

class FakeJournalRepository implements JournalRepository {
  FakeJournalRepository({JournalEntry? entry}) : _entry = entry;

  JournalEntry? _entry;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  String? lastStatus;

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    return JournalPage(
      items: _entry == null ? const [] : [_entry!],
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<JournalEntry> get(String id) async {
    final entry = _entry;
    if (entry == null) {
      throw StateError('No fake journal loaded');
    }
    return entry;
  }

  @override
  Future<JournalEntry> create({
    String? title,
    required String content,
    String status = 'active',
    String? entryDate,
    String? idempotencyKey,
  }) async {
    createCalls++;
    lastStatus = status;
    final entry = fakeJournal(
      id: 'journal-$createCalls',
      title: title,
      content: content,
      status: status,
    );
    _entry = entry;
    return entry;
  }

  @override
  Future<JournalEntry> update({
    required String id,
    required int version,
    String? title,
    required String content,
    required String status,
  }) async {
    updateCalls++;
    lastStatus = status;
    final base = _entry ?? fakeJournal(id: id);
    final entry = JournalEntry(
      id: id,
      title: title,
      content: content,
      entryDate: base.entryDate,
      status: status,
      version: version + 1,
      createdAt: base.createdAt,
      updatedAt: DateTime.utc(2026, 11, 16, 11),
    );
    _entry = entry;
    return entry;
  }

  @override
  Future<void> delete({required String id, required int version}) async {
    deleteCalls++;
    _entry = null;
  }

  @override
  Future<JournalChangePage> changes({String? cursor, int limit = 100}) async {
    return JournalChangePage(
      items: const [],
      nextCursor: null,
      hasMore: false,
      serverTime: DateTime.utc(2026, 11, 16),
    );
  }
}
