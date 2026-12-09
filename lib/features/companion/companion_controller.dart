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
    this.error,
    this.pendingMessage,
    this.newReplyId,
  });

  final List<Conversation> conversations;
  final Conversation? selected;
  final List<CompanionMessage> messages;

  /// Another conversation is being opened.
  final bool loading;
  final bool sending;
  final String? error;

  /// The user's message while its answer is on the way. Shown right away so
  /// the question never seems to vanish during the wait.
  final CompanionMessage? pendingMessage;

  /// The newest reply, which the screen scrolls to from its first line.
  final String? newReplyId;

  CompanionState copyWith({
    List<Conversation>? conversations,
    Conversation? selected,
    bool clearSelected = false,
    List<CompanionMessage>? messages,
    bool? loading,
    bool? sending,
    String? error,
    bool clearError = false,
    CompanionMessage? pendingMessage,
    bool clearPending = false,
    String? newReplyId,
  }) {
    return CompanionState(
      conversations: conversations ?? this.conversations,
      selected: clearSelected ? null : (selected ?? this.selected),
      messages: messages ?? this.messages,
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      error: clearError ? null : (error ?? this.error),
      pendingMessage: clearPending
          ? null
          : (pendingMessage ?? this.pendingMessage),
      newReplyId: newReplyId ?? this.newReplyId,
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
}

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

  /// Sends [content] to the open conversation. A retry of the same text keeps
  /// its idempotency key, so a message that did arrive is never made twice.
  Future<SendOutcome> send(String content) async {
    if (!canSend || content.isEmpty) return SendOutcome.ignored;
    final conversation = _current.selected!;

    final key = _pendingContent == content
        ? (_pendingKey ??= _uuid.v4())
        : (_pendingKey = _uuid.v4());
    _pendingContent = content;

    state = AsyncData(
      _current.copyWith(
        sending: true,
        clearError: true,
        pendingMessage: CompanionMessage(
          id: 'pending-$key',
          role: 'user',
          content: content,
          createdAt: DateTime.now(),
        ),
      ),
    );

    try {
      final result = await _repo.sendMessage(
        conversationId: conversation.id,
        content: content,
        idempotencyKey: key,
      );
      if (!ref.mounted) return SendOutcome.sent;
      _pendingKey = null;
      _pendingContent = null;
      state = AsyncData(
        _current.copyWith(
          messages: [
            ..._current.messages,
            result.userMessage,
            result.assistantMessage,
          ],
          clearPending: true,
          newReplyId: result.assistantMessage.id,
        ),
      );
      return SendOutcome.sent;
    } on ApiException catch (error) {
      if (!ref.mounted) return SendOutcome.failed;
      if (await _sessionEnded(error)) return SendOutcome.sessionEnded;
      state = AsyncData(
        _current.copyWith(clearPending: true, error: error.userMessage),
      );
      return error.isConsentRequired
          ? SendOutcome.needsConsent
          : SendOutcome.failed;
    } catch (_) {
      if (!ref.mounted) return SendOutcome.failed;
      state = AsyncData(
        _current.copyWith(clearPending: true, error: 'Pesan gagal dikirim.'),
      );
      return SendOutcome.failed;
    } finally {
      if (ref.mounted && state.hasValue) {
        state = AsyncData(_current.copyWith(sending: false));
      }
    }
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
