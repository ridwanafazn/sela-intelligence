import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'companion_models.dart';
import 'companion_repository.dart';

/// What the Companion screen shows: the conversations, the open one with its
/// messages, and the message that is on its way.
class CompanionState {
  const CompanionState({
    this.conversations = const [],
    this.selected,
    this.messages = const [],
    this.loading = false,
    this.sending = false,
    this.holding = false,
    this.error,
    this.pendingMessage,
    this.newReplyId,
    this.replacingFrom,
    this.olderCursor,
    this.firstPageId,
    this.loadingOlder = false,
    this.conversationCursor,
    this.loadingConversations = false,
    this.pendingChatId,
  });

  final List<Conversation> conversations;
  final Conversation? selected;
  final List<CompanionMessage> messages;

  /// Another conversation is being opened.
  final bool loading;
  final bool sending;

  /// The message has not left the phone yet and can still be taken back.
  final bool holding;
  final String? error;

  /// The user's message while its answer is on the way. Shown right away so
  /// the question never seems to vanish during the wait.
  final CompanionMessage? pendingMessage;

  /// The newest reply, which the screen scrolls to from its first line.
  final String? newReplyId;

  /// The message the pending one replaces. It and what follows are hidden while
  /// the answer is on its way, and return if none comes.
  final String? replacingFrom;

  /// Set while the server holds messages older than the ones here.
  final String? olderCursor;

  /// The oldest message of the page the chat opened with. The screen grows
  /// older pages upwards from it, so the reading position does not move.
  final String? firstPageId;

  final bool loadingOlder;

  /// Set while the server holds chats beyond the ones listed.
  final String? conversationCursor;
  final bool loadingConversations;

  /// The chat the pending message goes to, or null while it starts a new one.
  final String? pendingChatId;

  /// The pending message, when it belongs to what is on screen.
  CompanionMessage? get pendingHere =>
      pendingChatId == selected?.id ? pendingMessage : null;

  /// A chat is on screen, not the list of them.
  bool get inChat => selected != null || pendingHere != null;

  /// Back to the list of chats. A message on its way keeps going.
  CompanionState closed() => CompanionState(
    conversations: conversations,
    sending: sending,
    holding: holding,
    pendingMessage: pendingMessage,
    pendingChatId: pendingChatId,
    replacingFrom: replacingFrom,
    conversationCursor: conversationCursor,
  );

  /// The chat as just read from the server.
  CompanionState opened(MessagePage page) => _withPage(
    page.items,
    page.olderCursor,
    page.items.isEmpty ? null : page.items.first.id,
  );

  /// Older messages put in front of the ones here.
  CompanionState withOlder(MessagePage page) =>
      _withPage([...page.items, ...messages], page.olderCursor, firstPageId);

  CompanionState _withPage(
    List<CompanionMessage> messages,
    String? olderCursor,
    String? firstPageId,
  ) => CompanionState(
    conversations: conversations,
    selected: selected,
    messages: messages,
    loading: loading,
    sending: sending,
    holding: holding,
    error: error,
    pendingMessage: pendingMessage,
    newReplyId: newReplyId,
    replacingFrom: replacingFrom,
    olderCursor: olderCursor,
    firstPageId: firstPageId,
    conversationCursor: conversationCursor,
    loadingConversations: loadingConversations,
    pendingChatId: pendingChatId,
  );

  List<CompanionMessage> get shown {
    final at = messages.indexWhere((message) => message.id == replacingFrom);
    return at < 0 ? messages : messages.sublist(0, at);
  }

  /// The list with a page of chats put in as [conversations].
  CompanionState listed(List<Conversation> conversations, String? cursor) =>
      CompanionState(
        conversations: conversations,
        selected: selected,
        messages: messages,
        loading: loading,
        sending: sending,
        holding: holding,
        error: error,
        pendingMessage: pendingMessage,
        newReplyId: newReplyId,
        replacingFrom: replacingFrom,
        olderCursor: olderCursor,
        firstPageId: firstPageId,
        loadingOlder: loadingOlder,
        conversationCursor: cursor,
        pendingChatId: pendingChatId,
      );

  CompanionState copyWith({
    List<Conversation>? conversations,
    Conversation? selected,
    List<CompanionMessage>? messages,
    bool? loading,
    bool? sending,
    bool? holding,
    String? error,
    bool clearError = false,
    CompanionMessage? pendingMessage,
    bool clearPending = false,
    bool? loadingOlder,
    bool? loadingConversations,
    String? pendingChatId,
    String? newReplyId,
    String? replacingFrom,
  }) {
    return CompanionState(
      conversations: conversations ?? this.conversations,
      selected: selected ?? this.selected,
      messages: messages ?? this.messages,
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      holding: holding ?? this.holding,
      error: clearError ? null : (error ?? this.error),
      pendingMessage: clearPending
          ? null
          : (pendingMessage ?? this.pendingMessage),
      newReplyId: newReplyId ?? this.newReplyId,
      replacingFrom: clearPending
          ? null
          : (replacingFrom ?? this.replacingFrom),
      olderCursor: olderCursor,
      firstPageId: firstPageId,
      loadingOlder: loadingOlder ?? this.loadingOlder,
      conversationCursor: conversationCursor,
      loadingConversations: loadingConversations ?? this.loadingConversations,
      pendingChatId: clearPending
          ? null
          : (pendingChatId ?? this.pendingChatId),
    );
  }
}

/// How sending a message ended, for the screen to act on.
enum SendOutcome {
  /// Nothing was sent: no conversation open, or one send is already on its way.
  ignored,

  /// The reply is in.
  sent,

  /// It failed. The screen puts the text back so one tap sends it again, under
  /// the same idempotency key.
  failed,

  /// Like [failed], and the server keeps AI closed until age and terms are
  /// agreed. The screen asks now.
  needsConsent,

  /// The session ended, which the app handles.
  sessionEnded,

  /// The person stopped the wait before a reply was stored. The screen puts the
  /// text back.
  cancelled,
}

/// How long a message waits on the phone after Send, so a slip can be taken
/// back before anything reads it.
final companionSendDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 1500),
);

/// Dropped with the screen, so the next person to sign in on this phone never
/// sees the last person's conversations.
final companionProvider =
    AsyncNotifierProvider.autoDispose<CompanionController, CompanionState>(
      CompanionController.new,
    );

/// Sends feedback on one answer. The screen keeps what was ticked; this is the
/// only part that reaches the server.
final submitCompanionFeedbackProvider =
    Provider.autoDispose<
      Future<void> Function({
        required String messageId,
        required bool helpful,
        bool? sourceCorrect,
      })
    >((ref) {
      return ({
        required String messageId,
        required bool helpful,
        bool? sourceCorrect,
      }) => ref
          .read(companionRepositoryProvider)
          .submitFeedback(
            messageId: messageId,
            helpful: helpful,
            sourceCorrect: sourceCorrect,
          );
    });

class CompanionController extends AsyncNotifier<CompanionState> {
  static const _uuid = Uuid();

  String? _pendingKey;
  String? _pendingContent;
  String? _pendingReplace;
  String? _pendingChat;
  CancelToken? _cancel;
  bool _deleting = false;

  CompanionRepository get _repo => ref.read(companionRepositoryProvider);

  @override
  Future<CompanionState> build() async {
    try {
      final page = await _repo.listConversations();
      return CompanionState(
        conversations: page.items,
        conversationCursor: page.nextCursor,
      );
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return CompanionState(error: error.userMessage);
    } catch (_) {
      return const CompanionState(error: 'Tidak bisa memuat percakapan.');
    }
  }

  CompanionState get _current => state.requireValue;

  bool get canSend => state.hasValue && !_current.sending;

  /// Ends the session when the server says it is over. True when it did.
  Future<bool> _sessionEnded(ApiException error) async {
    if (!error.isUnauthenticated) return false;
    await ref.read(authControllerProvider.notifier).expireSession();
    return true;
  }

  Future<void> select(Conversation conversation) async {
    if (!state.hasValue ||
        _current.selected?.id == conversation.id ||
        _current.loading) {
      return;
    }
    state = AsyncData(
      _current.copyWith(
        selected: conversation,
        loading: true,
        clearError: true,
      ),
    );
    try {
      final page = await _repo.listMessages(conversation.id);
      if (!ref.mounted) return;
      state = AsyncData(_current.opened(page));
      // Chats from before names were made get one when opened again.
      if (page.items.any((message) => !message.isUser)) {
        unawaited(_name(conversation));
      }
    } on ApiException catch (error) {
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(error: error.userMessage));
      }
    } finally {
      if (ref.mounted) state = AsyncData(_current.copyWith(loading: false));
    }
  }

  /// Asks for a name for a chat that has none. Nothing waits on it, and a
  /// failure only leaves the chat unnamed.
  Future<void> _name(Conversation chat) async {
    if ((chat.title ?? '').trim().isNotEmpty) return;
    final String? title;
    try {
      title = (await _repo.nameConversation(chat.id)).title;
    } catch (_) {
      return;
    }
    if (!ref.mounted || !state.hasValue || (title ?? '').isEmpty) return;
    Conversation named(Conversation item) =>
        item.id != chat.id || (item.title ?? '').trim().isNotEmpty
        ? item
        : Conversation(
            id: item.id,
            title: title,
            createdAt: item.createdAt,
            updatedAt: item.updatedAt,
            preview: item.preview,
          );
    final selected = _current.selected;
    state = AsyncData(
      _current.copyWith(
        conversations: [for (final item in _current.conversations) named(item)],
        selected: selected == null ? null : named(selected),
      ),
    );
  }

  /// Leaves the open chat for the list, then reads the list again for its new
  /// order and preview.
  Future<void> close() async {
    if (!state.hasValue) return;
    state = AsyncData(_current.closed());
    try {
      final page = await _repo.listConversations();
      if (!ref.mounted) return;
      state = AsyncData(_current.listed(page.items, page.nextCursor));
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    }
  }

  Future<void> loadMoreConversations() async {
    final cursor = state.value?.conversationCursor;
    if (cursor == null || _current.loadingConversations) return;
    state = AsyncData(_current.copyWith(loadingConversations: true));
    try {
      final page = await _repo.listConversations(cursor: cursor);
      if (!ref.mounted || _current.conversationCursor != cursor) return;
      final known = {for (final item in _current.conversations) item.id};
      state = AsyncData(
        _current.listed([
          ..._current.conversations,
          ...page.items.where((item) => !known.contains(item.id)),
        ], page.nextCursor),
      );
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } finally {
      if (ref.mounted && _current.loadingConversations) {
        state = AsyncData(_current.copyWith(loadingConversations: false));
      }
    }
  }

  Future<void> rename(Conversation conversation, String title) async {
    try {
      final updated = await _repo.renameConversation(
        conversationId: conversation.id,
        title: title,
      );
      if (!ref.mounted) return;
      final renamed = Conversation(
        id: updated.id,
        title: updated.title,
        createdAt: updated.createdAt,
        updatedAt: updated.updatedAt,
        preview: conversation.preview,
      );
      state = AsyncData(
        _current.copyWith(
          conversations: [
            for (final item in _current.conversations)
              item.id == renamed.id ? renamed : item,
          ],
          selected: _current.selected?.id == renamed.id ? renamed : null,
        ),
      );
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    }
  }

  Future<void> delete(Conversation conversation) async {
    try {
      await _repo.deleteConversation(conversation.id);
      if (!ref.mounted) return;
      final now = _current.copyWith(
        conversations: [
          for (final item in _current.conversations)
            if (item.id != conversation.id) item,
        ],
        clearError: true,
      );
      state = AsyncData(
        now.selected?.id == conversation.id ? now.closed() : now,
      );
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    }
  }

  bool _loadingOlder = false;

  /// Brings in the page before the oldest message shown.
  Future<void> loadOlder() async {
    final now = state.value;
    final cursor = now?.olderCursor;
    final conversation = now?.selected;
    if (cursor == null || conversation == null || _loadingOlder) return;
    _loadingOlder = true;
    state = AsyncData(_current.copyWith(loadingOlder: true));
    try {
      final page = await _repo.listMessages(conversation.id, before: cursor);
      // The chat may have been changed or read again in the meantime.
      if (!ref.mounted ||
          _current.selected?.id != conversation.id ||
          _current.olderCursor != cursor) {
        return;
      }
      state = AsyncData(_current.withOlder(page));
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } finally {
      _loadingOlder = false;
      if (ref.mounted && _current.loadingOlder) {
        state = AsyncData(_current.copyWith(loadingOlder: false));
      }
    }
  }

  /// Removes the exchange [message] belongs to, then reads the chat again.
  Future<void> deleteMessage(CompanionMessage message) async {
    if (!canSend || _deleting) return;
    final conversation = _current.selected!;
    _deleting = true;
    try {
      await _repo.deleteMessage(message.id);
      final page = await _repo.listMessages(conversation.id);
      if (!ref.mounted || _current.selected?.id != conversation.id) return;
      state = AsyncData(_current.copyWith(clearError: true).opened(page));
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } finally {
      _deleting = false;
    }
  }

  /// Sends [content] to the open chat, or starts one with it. A retry of the same text keeps
  /// its idempotency key, so a message that did arrive is never made twice.
  /// [replaceFrom] edits that message, or asks it again.
  Future<SendOutcome> send(String content, {String? replaceFrom}) async {
    if (!canSend || content.isEmpty) return SendOutcome.ignored;
    var conversation = _current.selected;

    final key =
        _pendingContent == content &&
            _pendingReplace == replaceFrom &&
            _pendingChat == conversation?.id
        ? (_pendingKey ??= _uuid.v4())
        : (_pendingKey = _uuid.v4());
    _pendingContent = content;
    _pendingReplace = replaceFrom;
    _pendingChat = conversation?.id;
    final cancel = _cancel = CancelToken();
    final repo = _repo;
    final delay = ref.read(companionSendDelayProvider);

    state = AsyncData(
      _current.copyWith(
        sending: true,
        holding: delay > Duration.zero,
        clearError: true,
        replacingFrom: replaceFrom,
        pendingChatId: conversation?.id,
        pendingMessage: CompanionMessage(
          id: 'pending-$key',
          role: 'user',
          content: content,
          createdAt: DateTime.now(),
        ),
      ),
    );

    try {
      if (delay > Duration.zero) {
        await _hold(delay, cancel);
        if (cancel.isCancelled) {
          // Nothing left the phone, so there is nothing to read back.
          if (ref.mounted) {
            state = AsyncData(_current.copyWith(clearPending: true));
          }
          return SendOutcome.cancelled;
        }
        // Leaving the screen is not taking it back: it is still sent.
        if (ref.mounted) {
          state = AsyncData(_current.copyWith(holding: false));
        }
      }
      if (conversation == null) {
        // Made only now, so a message taken back leaves no empty chat.
        conversation = await repo.createConversation();
        _pendingChat = conversation.id;
        if (ref.mounted) {
          state = AsyncData(
            _current.copyWith(
              conversations: [conversation, ..._current.conversations],
              selected: conversation,
              messages: const [],
              pendingChatId: conversation.id,
            ),
          );
        }
      }
      final result = await repo.sendMessage(
        conversationId: conversation.id,
        content: content,
        idempotencyKey: key,
        cancel: cancel,
        replaceFrom: replaceFrom,
      );
      if (!ref.mounted) return SendOutcome.sent;
      _pendingKey = null;
      _pendingContent = null;
      final here = _current.selected?.id == conversation.id;
      state = AsyncData(
        _current.copyWith(
          messages: here
              ? [..._current.shown, result.userMessage, result.assistantMessage]
              : null,
          clearPending: true,
          newReplyId: here ? result.assistantMessage.id : null,
        ),
      );
      unawaited(_name(conversation));
      return SendOutcome.sent;
    } on ApiException catch (error) {
      if (!ref.mounted) return SendOutcome.failed;
      if (cancel.isCancelled) return _stopped(conversation);
      if (await _sessionEnded(error)) return SendOutcome.sessionEnded;
      state = AsyncData(
        _current.copyWith(clearPending: true, error: error.userMessage),
      );
      return error.isConsentRequired
          ? SendOutcome.needsConsent
          : SendOutcome.failed;
    } catch (_) {
      if (!ref.mounted) return SendOutcome.failed;
      if (cancel.isCancelled) return _stopped(conversation);
      state = AsyncData(
        _current.copyWith(clearPending: true, error: 'Pesan gagal dikirim.'),
      );
      return SendOutcome.failed;
    } finally {
      if (ref.mounted && state.hasValue) {
        state = AsyncData(_current.copyWith(sending: false, holding: false));
      }
    }
  }

  /// Takes back a message still waiting on the phone, or stops waiting for the
  /// reply to one already sent.
  void stop() => _cancel?.cancel();

  Future<void> _hold(Duration delay, CancelToken cancel) async {
    final elapsed = Completer<void>();
    final timer = Timer(delay, elapsed.complete);
    await Future.any([elapsed.future, cancel.whenCancel]);
    timer.cancel();
  }

  /// The server drops a send it has no reply for. It may have stored one just
  /// before the stop arrived, so the chat is read again. Without a stored reply
  /// the key is kept: if the stop never reached the server, sending the text
  /// again then gets the same reply instead of making a second message.
  Future<SendOutcome> _stopped(Conversation? conversation) async {
    // Stopped before there was a chat to read.
    if (conversation == null) {
      state = AsyncData(_current.copyWith(clearPending: true));
      return SendOutcome.cancelled;
    }
    MessagePage? page;
    try {
      page = await _repo.listMessages(conversation.id);
    } catch (_) {
      // Unreadable now; the next time the chat opens shows what was kept.
    }
    if (!ref.mounted) return SendOutcome.cancelled;
    final stored = page?.items ?? const <CompanionMessage>[];
    final known = {for (final message in _current.messages) message.id};
    final reply =
        _current.selected?.id == conversation.id &&
            stored.isNotEmpty &&
            !stored.last.isUser &&
            !known.contains(stored.last.id)
        ? stored.last
        : null;
    if (reply != null) {
      _pendingKey = null;
      _pendingContent = null;
    }
    final settled = _current.copyWith(
      clearPending: true,
      newReplyId: reply?.id,
    );
    state = AsyncData(reply == null ? settled : settled.opened(page!));
    return reply == null ? SendOutcome.cancelled : SendOutcome.sent;
  }

  /// The composer changed. Text other than the one that failed is a new
  /// message, so it gets a new idempotency key.
  void typed(String text) {
    if (_pendingContent != null && text.trim() != _pendingContent) {
      _pendingKey = null;
      _pendingContent = null;
    }
  }

  /// The person agreed to the terms, so the message can go again.
  void consentSaved() {
    if (state.hasValue) state = AsyncData(_current.copyWith(clearError: true));
  }
}
