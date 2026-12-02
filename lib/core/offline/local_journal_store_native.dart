import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_sqlcipher/sqflite.dart';

import 'local_journal_store.dart';

class NativeJournalStore implements LocalJournalStore {
  NativeJournalStore({FlutterSecureStorage? secureStorage})
    : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _keyName = 'sela.journal.db.key';
  static const _databaseName = 'sela_journal.db';

  final FlutterSecureStorage _secureStorage;
  Database? _database;
  String? _databasePath;
  Future<void>? _initializing;

  @override
  bool get available => true;

  @override
  bool get encrypted => true;

  @override
  Future<void> initialize() {
    final existing = _initializing;
    if (existing != null) {
      return existing;
    }
    final future = _open();
    _initializing = future;
    return future.whenComplete(() => _initializing = null);
  }

  Future<void> _open() async {
    if (_database != null) {
      return;
    }
    final key = await _loadOrCreateKey();
    _databasePath = path.join(await getDatabasesPath(), _databaseName);
    try {
      _database = await _openEncryptedDatabase(key);
    } on DatabaseException catch (error) {
      if (!_isNotADatabaseError(error)) {
        rethrow;
      }
      // The database file can outlive its encryption key after an OS restore
      // or a failed key migration. Recreate only the local cache so the app
      // can recover without clearing the session or the whole app.
      await deleteDatabase(_databasePath!);
      _database = await _openEncryptedDatabase(key);
    }
  }

  Future<Database> _openEncryptedDatabase(String key) {
    return openDatabase(
      _databasePath!,
      password: key,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE journal_cache (
            local_id TEXT PRIMARY KEY,
            remote_id TEXT,
            title TEXT,
            content TEXT NOT NULL,
            entry_date TEXT NOT NULL,
            status TEXT NOT NULL,
            version INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            pending_sync INTEGER NOT NULL DEFAULT 0,
            conflict INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute(
          'CREATE INDEX journal_cache_remote_id_idx ON journal_cache (remote_id)',
        );
        await db.execute('''
          CREATE TABLE journal_outbox (
            local_id TEXT PRIMARY KEY,
            operation TEXT NOT NULL,
            remote_id TEXT,
            base_version INTEGER NOT NULL,
            title TEXT,
            content TEXT NOT NULL,
            entry_date TEXT NOT NULL,
            status TEXT NOT NULL,
            idempotency_key TEXT NOT NULL,
            created_at TEXT NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0,
            last_error TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_state (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await _createReadCache(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createReadCache(db);
        }
      },
    );
  }

  bool _isNotADatabaseError(DatabaseException error) {
    final message = error.toString().toLowerCase();
    return message.contains('not a database') ||
        message.contains('code 26') ||
        message.contains('sqlitenotadatabase');
  }

  Future<void> _createReadCache(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS read_cache (
        cache_key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS read_cache_updated_idx '
      'ON read_cache (updated_at)',
    );
  }

  Future<String> _loadOrCreateKey() async {
    final existing = await _secureStorage.read(key: _keyName);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final key = base64UrlEncode(bytes);
    await _secureStorage.write(key: _keyName, value: key);
    return key;
  }

  Database get _db {
    final db = _database;
    if (db == null) {
      throw StateError('Journal store is not initialized.');
    }
    return db;
  }

  @override
  Future<List<LocalJournalRecord>> list({
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    await initialize();
    final where = <String>['deleted = 0'];
    final args = <Object?>[];
    if (query != null && query.trim().isNotEmpty) {
      where.add('(lower(title) LIKE ? OR lower(content) LIKE ?)');
      final needle = '%${query.trim().toLowerCase()}%';
      args
        ..add(needle)
        ..add(needle);
    }
    if (status != null && status.isNotEmpty) {
      where.add('status = ?');
      args.add(status);
    }
    if (from != null && from.isNotEmpty) {
      where.add('entry_date >= ?');
      args.add(from);
    }
    if (to != null && to.isNotEmpty) {
      where.add('entry_date <= ?');
      args.add(to);
    }
    final rows = await _db.query(
      'journal_cache',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'entry_date DESC, local_id DESC',
    );
    return rows.map(_recordFromRow).toList(growable: false);
  }

  @override
  Future<LocalJournalRecord?> find(String idOrRemoteId) async {
    await initialize();
    final rows = await _db.query(
      'journal_cache',
      where: 'local_id = ? OR remote_id = ?',
      whereArgs: [idOrRemoteId, idOrRemoteId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _recordFromRow(rows.first);
  }

  @override
  Future<void> upsert(LocalJournalRecord record) async {
    await initialize();
    await _db.insert(
      'journal_cache',
      _recordToRow(record),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> remove(String localId) async {
    await initialize();
    await _db.delete(
      'journal_cache',
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  @override
  Future<void> enqueue(OutboxRecord record) async {
    await initialize();
    await _db.insert(
      'journal_outbox',
      _outboxToRow(record),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateOutbox(OutboxRecord record) => enqueue(record);

  @override
  Future<void> removeOutbox(String localId) async {
    await initialize();
    await _db.delete(
      'journal_outbox',
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  @override
  Future<List<OutboxRecord>> outbox() async {
    await initialize();
    final rows = await _db.query('journal_outbox', orderBy: 'created_at ASC');
    return rows.map(_outboxFromRow).toList(growable: false);
  }

  @override
  Future<String?> syncCursor() async {
    await initialize();
    final rows = await _db.query(
      'sync_state',
      where: 'key = ?',
      whereArgs: ['journal_cursor'],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  @override
  Future<void> setSyncCursor(String cursor) async {
    await initialize();
    await _db.insert('sync_state', {
      'key': 'journal_cursor',
      'value': cursor,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Object?> getCachedResponse(String key) async {
    await initialize();
    final rows = await _db.query(
      'read_cache',
      columns: ['payload'],
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final payload = rows.first['payload'];
    if (payload is! String) {
      return null;
    }
    try {
      return jsonDecode(payload);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> putCachedResponse(String key, Object payload) async {
    await initialize();
    await _db.insert('read_cache', {
      'cache_key': key,
      'payload': jsonEncode(payload),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await _db.rawDelete(
      'DELETE FROM read_cache WHERE cache_key NOT IN '
      '(SELECT cache_key FROM read_cache ORDER BY updated_at DESC LIMIT 500)',
    );
  }

  @override
  Future<void> clearReadCache() async {
    await initialize();
    await _db.delete('read_cache');
  }

  @override
  Future<void> clear() async {
    final dbPath = _databasePath;
    await _database?.close();
    _database = null;
    if (dbPath != null) {
      await deleteDatabase(dbPath);
    }
    await _secureStorage.delete(key: _keyName);
  }

  @override
  Future<void> dispose() async {
    await _database?.close();
    _database = null;
  }

  LocalJournalRecord _recordFromRow(Map<String, Object?> row) {
    return LocalJournalRecord(
      localId: row['local_id'] as String,
      remoteId: row['remote_id'] as String?,
      title: row['title'] as String?,
      content: row['content'] as String,
      entryDate: row['entry_date'] as String,
      status: row['status'] as String,
      version: (row['version'] as num).toInt(),
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
      deleted: (row['deleted'] as num).toInt() == 1,
      pendingSync: (row['pending_sync'] as num).toInt() == 1,
      conflict: (row['conflict'] as num).toInt() == 1,
    );
  }

  Map<String, Object?> _recordToRow(LocalJournalRecord record) {
    return {
      'local_id': record.localId,
      'remote_id': record.remoteId,
      'title': record.title,
      'content': record.content,
      'entry_date': record.entryDate,
      'status': record.status,
      'version': record.version,
      'created_at': record.createdAt.toUtc().toIso8601String(),
      'updated_at': record.updatedAt.toUtc().toIso8601String(),
      'deleted': record.deleted ? 1 : 0,
      'pending_sync': record.pendingSync ? 1 : 0,
      'conflict': record.conflict ? 1 : 0,
    };
  }

  OutboxRecord _outboxFromRow(Map<String, Object?> row) {
    return OutboxRecord(
      localId: row['local_id'] as String,
      operation: OutboxOperation.values.firstWhere(
        (value) => value.name == row['operation'],
      ),
      remoteId: row['remote_id'] as String?,
      baseVersion: (row['base_version'] as num).toInt(),
      title: row['title'] as String?,
      content: row['content'] as String,
      entryDate: row['entry_date'] as String,
      status: row['status'] as String,
      idempotencyKey: row['idempotency_key'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      attempts: (row['attempts'] as num).toInt(),
      lastError: row['last_error'] as String?,
    );
  }

  Map<String, Object?> _outboxToRow(OutboxRecord record) {
    return {
      'local_id': record.localId,
      'operation': record.operation.name,
      'remote_id': record.remoteId,
      'base_version': record.baseVersion,
      'title': record.title,
      'content': record.content,
      'entry_date': record.entryDate,
      'status': record.status,
      'idempotency_key': record.idempotencyKey,
      'created_at': record.createdAt.toUtc().toIso8601String(),
      'attempts': record.attempts,
      'last_error': record.lastError,
    };
  }
}

LocalJournalStore createNativeJournalStore() => NativeJournalStore();

LocalJournalStore createJournalStore() {
  return NativeJournalStore();
}
