import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/companion/companion_controller.dart';
import 'package:sela/features/companion/companion_models.dart';
import 'package:sela/features/companion/companion_repository.dart';

final _now = DateTime.utc(2026, 12, 9);
const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

Conversation _conversation(String id, {String? title}) =>
    Conversation(id: id, title: title, createdAt: _now, updatedAt: _now);

CompanionMessage _message(String id, String role, String content) =>
    CompanionMessage(id: id, role: role, content: content, createdAt: _now);

class _Repo implements CompanionRepository {
  /// Chats asked for a name, and the name handed back.
  final namedIds = <String>[];
  String? givenName;

  @override
  Future<Conversation> nameConversation(String conversationId) async {
    namedIds.add(conversationId);
    return Conversation(
      id: conversationId,
      title: givenName,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
  }

  var conversations = [_conversation('c1'), _conversation('c2')];
  final messages = <String, List<CompanionMessage>>{
    'c1': [_message('m1', 'user', 'Halo')],
    'c2': [_message('m2', 'user', 'Hai')],
  };
  Object? listError;
  String? conversationCursor;
  List<Conversation> moreConversations = const [];
  Object? sendError;
  Object? deleteError;
  Completer<void>? gate;
  final keys = <String?>[];
  String? cursor;
  final older = <String, MessagePage>{};
  final replaced = <String?>[];
  final created = <String>[];
  final deleted = <String>[];
  var sent = 0;

  @override
  Future<ConversationPage> listConversations({
    int limit = 20,
    String? cursor,
  }) async {
    final error = listError;
    if (error is ApiException) throw error;
    if (cursor != null) return ConversationPage(moreConversations);
    return ConversationPage(conversations, nextCursor: conversationCursor);
  }

  @override
  Future<Conversation> createConversation({String? title}) async {
    final conversation = _conversation('new${created.length}');
    created.add(conversation.id);
    messages[conversation.id] = [];
    return conversation;
  }

  @override
  Future<Conversation> renameConversation({
    required String conversationId,
    required String title,
  }) async {
    final renamed = _conversation(conversationId, title: title);
    conversations = [
      for (final c in conversations) c.id == conversationId ? renamed : c,
    ];
    return renamed;
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    final error = deleteError;
    if (error is ApiException) throw error;
    deleted.add(conversationId);
    conversations = [
      for (final c in conversations)
        if (c.id != conversationId) c,
    ];
  }

  @override
  Future<MessagePage> listMessages(
    String conversationId, {
    int limit = 50,
    String? before,
  }) async {
    if (before != null) return older[before]!;
    return MessagePage(
      messages[conversationId] ?? const [],
      olderCursor: cursor,
    );
  }

  @override
  Future<SendResult> sendMessage({
    required String conversationId,
    required String content,
    String? idempotencyKey,
    CancelToken? cancel,
    String? replaceFrom,
  }) async {
    keys.add(idempotencyKey);
    replaced.add(replaceFrom);
    final held = gate;
    if (held != null) await Future.any([held.future, cancel!.whenCancel]);
    if (cancel?.isCancelled ?? false) {
      throw const ApiException(code: 'CANCELLED', message: 'cancelled');
    }
    final error = sendError;
    if (error is ApiException) throw error;
    sent++;
    return SendResult(
      userMessage: _message('u$sent', 'user', content),
      assistantMessage: _message('a$sent', 'assistant', 'Jawab $sent'),
    );
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    final error = deleteError;
    if (error is ApiException) throw error;
    deleted.add(messageId);
    messages['c1'] = [
      for (final m in messages['c1']!)
        if (m.id != messageId) m,
    ];
  }

  @override
  Future<void> submitFeedback({
    required String messageId,
    required bool helpful,
    bool? sourceCorrect,
  }) async {}
}

Future<(ProviderContainer, _Repo)> _setup({
  Object? listError,
  Duration delay = Duration.zero,
  void Function(_Repo)? arrange,
  // Most cases start inside the first chat.
  bool open = true,
}) async {
  final repo = _Repo()..listError = listError;
  arrange?.call(repo);
  final container = ProviderContainer(
    overrides: [
      companionRepositoryProvider.overrideWithValue(repo),
      companionSendDelayProvider.overrideWithValue(delay),
    ],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(companionProvider, (_, _) {});
  final state = await container.read(companionProvider.future);
  if (open && state.conversations.isNotEmpty) {
    await container
        .read(companionProvider.notifier)
        .select(state.conversations.first);
  }
  return (container, repo);
}

CompanionState _now_(ProviderContainer c) =>
    c.read(companionProvider).requireValue;

CompanionController _ctl(ProviderContainer c) =>
    c.read(companionProvider.notifier);

void main() {
  test('opens on the list, with no chat read', () async {
    final (c, repo) = await _setup(open: false);

    expect(_now_(c).conversations, hasLength(2));
    expect(_now_(c).selected, isNull);
    expect(_now_(c).messages, isEmpty);
    expect(repo.created, isEmpty);
  });

  test('a new chat is named after its first reply', () async {
    final (c, repo) = await _setup(
      open: false,
      arrange: (repo) => repo.givenName = 'revisi malam hari',
    );

    await _ctl(c).send('Aku begadang revisi');
    await Future<void>.delayed(Duration.zero);

    expect(repo.namedIds, ['new0']);
    expect(_now_(c).selected?.title, 'revisi malam hari');
    expect(_now_(c).conversations.first.title, 'revisi malam hari');
  });

  test('the first message of a new chat creates it', () async {
    final (c, repo) = await _setup(open: false);

    expect(await _ctl(c).send('Apa kabar'), SendOutcome.sent);

    expect(repo.created, ['new0']);
    expect(_now_(c).selected?.id, 'new0');
    expect(_now_(c).conversations.first.id, 'new0');
    expect(_now_(c).messages.map((m) => m.id), ['u1', 'a1']);
  });

  test('a new chat taken back in time leaves nothing behind', () async {
    final (c, repo) = await _setup(
      open: false,
      delay: const Duration(minutes: 1),
    );

    final sending = _ctl(c).send('Apa kabar');
    expect(_now_(c).inChat, isTrue);
    _ctl(c).stop();

    expect(await sending, SendOutcome.cancelled);
    expect(repo.created, isEmpty);
    expect(_now_(c).inChat, isFalse);
  });

  test('a retry of a new chat stays in it, under the same key', () async {
    final (c, repo) = await _setup(
      open: false,
      arrange: (r) => r.sendError = _offline,
    );

    await _ctl(c).send('Halo');
    await _ctl(c).send('Halo');

    expect(repo.created, ['new0']);
    expect(repo.keys.toSet(), hasLength(1));
  });

  test('the same words in another new chat get a new key', () async {
    final (c, repo) = await _setup(
      open: false,
      arrange: (r) => r.sendError = _offline,
    );

    await _ctl(c).send('Halo');
    await _ctl(c).close();
    await _ctl(c).send('Halo');

    expect(repo.created, ['new0', 'new1']);
    expect(repo.keys.toSet(), hasLength(2));
  });

  test('leaving a chat keeps its pending message out of the list', () async {
    final (c, repo) = await _setup(arrange: (r) => r.gate = Completer<void>());

    final sending = _ctl(c).send('Apa kabar');
    await _ctl(c).close();

    expect(_now_(c).inChat, isFalse);
    expect(_now_(c).sending, isTrue);
    repo.gate!.complete();
    expect(await sending, SendOutcome.sent);
    expect(_now_(c).inChat, isFalse);
    expect(_now_(c).messages, isEmpty);
  });

  test('more chats are added after the ones listed', () async {
    final (c, _) = await _setup(
      open: false,
      arrange: (r) {
        r.conversationCursor = 'p2';
        r.moreConversations = [_conversation('c2'), _conversation('c3')];
      },
    );

    await _ctl(c).loadMoreConversations();

    expect(_now_(c).conversations.map((x) => x.id), ['c1', 'c2', 'c3']);
    expect(_now_(c).conversationCursor, isNull);
    expect(_now_(c).loadingConversations, isFalse);
  });

  test('a failed read of the list is a message', () async {
    final (c, _) = await _setup(listError: _offline);

    expect(_now_(c).error, contains('Tidak bisa terhubung'));
    expect(_now_(c).inChat, isFalse);
  });

  test('switching conversations reads its messages', () async {
    final (c, _) = await _setup();

    await _ctl(c).select(_conversation('c2'));

    expect(_now_(c).selected?.id, 'c2');
    expect(_now_(c).messages.single.content, 'Hai');
    expect(_now_(c).loading, isFalse);
  });

  test(
    'a message and its reply are added, and the reply is marked new',
    () async {
      final (c, _) = await _setup();

      final outcome = await _ctl(c).send('Apa kabar');

      expect(outcome, SendOutcome.sent);
      expect(_now_(c).messages.map((m) => m.id), ['m1', 'u1', 'a1']);
      expect(_now_(c).newReplyId, 'a1');
      expect(_now_(c).pendingMessage, isNull);
      expect(_now_(c).sending, isFalse);
    },
  );

  test('the question shows at once while the answer is on its way', () async {
    final (c, repo) = await _setup(arrange: (r) => r.gate = Completer<void>());

    final future = _ctl(c).send('Apa kabar');

    expect(_now_(c).pendingMessage?.content, 'Apa kabar');
    expect(_now_(c).sending, isTrue);
    expect(_ctl(c).canSend, isFalse);
    expect(await _ctl(c).send('lagi'), SendOutcome.ignored);

    repo.gate!.complete();
    await future;
    expect(_now_(c).pendingMessage, isNull);
  });

  test('stopping drops the question, and a resend keeps its key', () async {
    final (c, repo) = await _setup(arrange: (r) => r.gate = Completer<void>());

    final future = _ctl(c).send('Apa kabar');
    _ctl(c).stop();

    expect(await future, SendOutcome.cancelled);
    expect(_now_(c).messages.map((m) => m.id), ['m1']);
    expect(_now_(c).pendingMessage, isNull);
    expect(_now_(c).sending, isFalse);
    expect(_now_(c).error, isNull);

    repo.gate = null;
    expect(await _ctl(c).send('Apa kabar'), SendOutcome.sent);
    expect(repo.keys[1], repo.keys[0]);
  });

  test('taking a message back in time sends nothing', () async {
    final (c, repo) = await _setup(delay: const Duration(minutes: 1));

    final future = _ctl(c).send('Apa kabar');
    expect(_now_(c).holding, isTrue);
    expect(_now_(c).pendingMessage?.content, 'Apa kabar');
    _ctl(c).stop();

    expect(await future, SendOutcome.cancelled);
    expect(repo.keys, isEmpty);
    expect(_now_(c).pendingMessage, isNull);
    expect(_now_(c).holding, isFalse);
    expect(_ctl(c).canSend, isTrue);
  });

  test('a message goes out once the wait is over', () async {
    final (c, repo) = await _setup(delay: const Duration(milliseconds: 10));

    expect(await _ctl(c).send('Apa kabar'), SendOutcome.sent);

    expect(repo.keys, hasLength(1));
    expect(_now_(c).holding, isFalse);
  });

  test('a reply stored before the stop arrived is shown', () async {
    final (c, repo) = await _setup(arrange: (r) => r.gate = Completer<void>());

    final future = _ctl(c).send('Apa kabar');
    repo.messages['c1'] = [
      ...repo.messages['c1']!,
      _message('u9', 'user', 'Apa kabar'),
      _message('a9', 'assistant', 'Baik'),
    ];
    _ctl(c).stop();

    expect(await future, SendOutcome.sent);
    expect(_now_(c).messages.map((m) => m.id), ['m1', 'u9', 'a9']);
    expect(_now_(c).newReplyId, 'a9');
  });

  test('a retry of the same text keeps its idempotency key', () async {
    final (c, repo) = await _setup(arrange: (r) => r.sendError = _offline);

    expect(await _ctl(c).send('Apa kabar'), SendOutcome.failed);
    expect(_now_(c).error, contains('Tidak bisa terhubung'));
    expect(_now_(c).pendingMessage, isNull);

    repo.sendError = null;
    expect(await _ctl(c).send('Apa kabar'), SendOutcome.sent);

    expect(repo.keys, hasLength(2));
    expect(repo.keys[0], isNotNull);
    expect(repo.keys[1], repo.keys[0]);
  });

  test('other text gets a new key', () async {
    final (c, repo) = await _setup(arrange: (r) => r.sendError = _offline);

    await _ctl(c).send('Apa kabar');
    await _ctl(c).send('Hal lain');

    expect(repo.keys[1], isNot(repo.keys[0]));
  });

  test('editing the composer forgets the key of the failed text', () async {
    final (c, repo) = await _setup(arrange: (r) => r.sendError = _offline);

    await _ctl(c).send('Apa kabar');
    _ctl(c).typed('Apa kabar?');
    await _ctl(c).send('Apa kabar');

    expect(repo.keys[1], isNot(repo.keys[0]));
  });

  test('a sent message starts the next one on a new key', () async {
    final (c, repo) = await _setup();

    await _ctl(c).send('Sama');
    await _ctl(c).send('Sama');

    expect(repo.keys[1], isNot(repo.keys[0]));
  });

  test('asks for consent when the server wants it', () async {
    final (c, _) = await _setup(
      arrange: (r) => r.sendError = const ApiException(
        code: 'CONSENT_REQUIRED',
        message: 'consent',
        statusCode: 403,
      ),
    );

    final outcome = await _ctl(c).send('Apa kabar');

    expect(outcome, SendOutcome.needsConsent);
    expect(_now_(c).error, isNotNull);

    _ctl(c).consentSaved();
    expect(_now_(c).error, isNull);
  });

  test('renaming keeps the conversation open under its new name', () async {
    final (c, _) = await _setup();

    await _ctl(c).rename(_now_(c).selected!, 'Kerja');

    expect(_now_(c).selected?.title, 'Kerja');
    expect(_now_(c).conversations.first.title, 'Kerja');
  });

  test('deleting the open chat goes back to the list', () async {
    final (c, repo) = await _setup();

    await _ctl(c).delete(_now_(c).selected!);

    expect(repo.deleted, ['c1']);
    expect(_now_(c).conversations.map((x) => x.id), ['c2']);
    expect(_now_(c).inChat, isFalse);
    expect(_now_(c).messages, isEmpty);
  });

  test('a refused delete says why and keeps the conversation', () async {
    final (c, _) = await _setup(arrange: (r) => r.deleteError = _offline);

    await _ctl(c).delete(_now_(c).selected!);

    expect(_now_(c).selected?.id, 'c1');
    expect(_now_(c).conversations, hasLength(2));
    expect(_now_(c).error, contains('Tidak bisa terhubung'));
  });

  test('an edit hides what it replaces and drops it once answered', () async {
    final (c, repo) = await _setup(arrange: (r) => r.gate = Completer<void>());

    final future = _ctl(c).send('Halo lagi', replaceFrom: 'm1');

    expect(_now_(c).shown, isEmpty);
    expect(_now_(c).messages, hasLength(1));
    repo.gate!.complete();
    expect(await future, SendOutcome.sent);
    expect(repo.replaced, ['m1']);
    expect(_now_(c).messages.map((m) => m.id), ['u1', 'a1']);
    expect(_now_(c).replacingFrom, isNull);
  });

  test('a stopped or failed edit shows the old messages again', () async {
    final (c, repo) = await _setup(delay: const Duration(minutes: 1));

    final future = _ctl(c).send('Halo lagi', replaceFrom: 'm1');
    _ctl(c).stop();

    expect(await future, SendOutcome.cancelled);
    expect(_now_(c).shown.map((m) => m.id), ['m1']);
    expect(repo.keys, isEmpty);
  });

  test('the same text as an edit does not reuse a plain send key', () async {
    final (c, repo) = await _setup(arrange: (r) => r.sendError = _offline);

    await _ctl(c).send('Halo');
    await _ctl(c).send('Halo', replaceFrom: 'm1');

    expect(repo.keys[1], isNot(repo.keys[0]));
  });

  test('deleting a message reads the chat again', () async {
    final (c, repo) = await _setup();

    await _ctl(c).deleteMessage(_now_(c).messages.single);

    expect(repo.deleted, ['m1']);
    expect(_now_(c).messages, isEmpty);
  });

  test('a refused message delete says why and keeps it', () async {
    final (c, _) = await _setup(arrange: (r) => r.deleteError = _offline);

    await _ctl(c).deleteMessage(_now_(c).messages.single);

    expect(_now_(c).error, contains('Tidak bisa terhubung'));
    expect(_now_(c).messages, hasLength(1));
  });

  test('older messages are put in front, once', () async {
    final (c, _) = await _setup(
      arrange: (r) {
        r.cursor = 'p2';
        r.older['p2'] = MessagePage([_message('m0', 'user', 'Dulu')]);
      },
    );

    await _ctl(c).loadOlder();
    await _ctl(c).loadOlder();

    expect(_now_(c).messages.map((m) => m.id), ['m0', 'm1']);
    expect(_now_(c).olderCursor, isNull);
    expect(_now_(c).firstPageId, 'm1');
  });

  test('a send keeps the older pages and where they start', () async {
    final (c, _) = await _setup(
      arrange: (r) {
        r.cursor = 'p2';
        r.older['p2'] = MessagePage([_message('m0', 'user', 'Dulu')]);
      },
    );

    await _ctl(c).loadOlder();
    await _ctl(c).send('Apa kabar');

    expect(_now_(c).messages.map((m) => m.id), ['m0', 'm1', 'u1', 'a1']);
    expect(_now_(c).firstPageId, 'm1');
  });
}
