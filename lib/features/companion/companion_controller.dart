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

  List<CompanionMessage> get shown {
    final at = messages.indexWhere((message) => message.id == replacingFrom);
    return at < 0 ? messages : messages.sublist(0, at);
  }

  CompanionState copyWith({
    List<Conversation>? conversations,
    Conversation? selected,
    bool clearSelected = false,
    List<CompanionMessage>? messages,
    bool? loading,
    bool? sending,
    bool? holding,
    String? error,
    bool clearError = false,
    CompanionMessage? pendingMessage,
    bool clearPending = false,
    String? newReplyId,
    String? replacingFrom,
  }) {
    return CompanionState(
      conversations: conversations ?? this.conversations,
      selected: clearSelected ? null : (selected ?? this.selected),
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
  CancelToken? _cancel;
  bool _deleting = false;

  CompanionRepository get _repo => ref.read(companionRepositoryProvider);

  @override
  Future<CompanionState> build() async {
    try {
      final listed = await _repo.listConversations();
      final conversations = listed.isEmpty
          ? [await _repo.createConversation()]
          : listed;
      final selected = conversations.first;
      final messages = await _repo.listMessages(selected.id);
      return CompanionState(
        conversations: conversations,
        selected: selected,
        messages: messages,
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

  bool get canSend =>
      state.hasValue && _current.selected != null && !_current.sending;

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
      final messages = await _repo.listMessages(conversation.id);
      if (!ref.mounted) return;
      state = AsyncData(_current.copyWith(messages: messages));
    } on ApiException catch (error) {
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(error: error.userMessage));
      }
    } finally {
      if (ref.mounted) state = AsyncData(_current.copyWith(loading: false));
    }
  }

  Future<void> newConversation() async {
    if (!state.hasValue) return;
    try {
      final created = await _repo.createConversation();
      if (!ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          conversations: [created, ..._current.conversations],
          selected: created,
          messages: const [],
        ),
      );
    } on ApiException catch (error) {
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(error: error.userMessage));
      }
    }
  }

  Future<void> rename(String title) async {
    final conversation = state.value?.selected;
    if (conversation == null) return;
    try {
      final updated = await _repo.renameConversation(
        conversationId: conversation.id,
        title: title,
      );
      final conversations = await _repo.listConversations();
      if (!ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          conversations: conversations,
          selected: conversations.firstWhere(
            (item) => item.id == updated.id,
            orElse: () => updated,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    }
  }

  Future<void> deleteSelected() async {
    final conversation = state.value?.selected;
    if (conversation == null) return;
    try {
      await _repo.deleteConversation(conversation.id);
      if (!ref.mounted) return;
      final before = _current.conversations;
      final removedIndex = before.indexWhere(
        (item) => item.id == conversation.id,
      );
      final rest = [
        for (final item in before)
          if (item.id != conversation.id) item,
      ];
      state = AsyncData(
        _current.copyWith(
          conversations: rest,
          messages: const [],
          clearSelected: true,
        ),
      );
      if (rest.isEmpty) {
        await newConversation();
      } else {
        final next = removedIndex < 0
            ? 0
            : (removedIndex >= rest.length ? rest.length - 1 : removedIndex);
        await select(rest[next]);
      }
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    }
  }

  /// Removes the exchange [message] belongs to, then reads the chat again.
  Future<void> deleteMessage(CompanionMessage message) async {
    if (!canSend || _deleting) return;
    final conversation = _current.selected!;
    _deleting = true;
    try {
      await _repo.deleteMessage(message.id);
      final messages = await _repo.listMessages(conversation.id);
      if (!ref.mounted || _current.selected?.id != conversation.id) return;
      state = AsyncData(
        _current.copyWith(messages: messages, clearError: true),
      );
    } on ApiException catch (error) {
      if (!ref.mounted || await _sessionEnded(error)) return;
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } finally {
      _deleting = false;
    }
  }

  /// Sends [content] to the open conversation. A retry of the same text keeps
  /// its idempotency key, so a message that did arrive is never made twice.
  /// [replaceFrom] edits that message, or asks it again.
  Future<SendOutcome> send(String content, {String? replaceFrom}) async {
    if (!canSend || content.isEmpty) return SendOutcome.ignored;
    final conversation = _current.selected!;

    final key = _pendingContent == content && _pendingReplace == replaceFrom
        ? (_pendingKey ??= _uuid.v4())
        : (_pendingKey = _uuid.v4());
    _pendingContent = content;
    _pendingReplace = replaceFrom;
    final cancel = _cancel = CancelToken();
    final repo = _repo;
    final delay = ref.read(companionSendDelayProvider);

    state = AsyncData(
      _current.copyWith(
        sending: true,
        holding: delay > Duration.zero,
        clearError: true,
        replacingFrom: replaceFrom,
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
  Future<SendOutcome> _stopped(Conversation conversation) async {
    var stored = const <CompanionMessage>[];
    try {
      stored = await _repo.listMessages(conversation.id);
    } catch (_) {
      // Unreadable now; the next time the chat opens shows what was kept.
    }
    if (!ref.mounted) return SendOutcome.cancelled;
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
    state = AsyncData(
      _current.copyWith(
        messages: reply == null ? null : stored,
        clearPending: true,
        newReplyId: reply?.id,
      ),
    );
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
