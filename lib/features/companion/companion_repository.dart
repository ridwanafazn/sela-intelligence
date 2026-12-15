import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'companion_models.dart';

abstract class CompanionRepository {
  /// The most recently used chats, or with [cursor] the page after one.
  Future<ConversationPage> listConversations({int limit = 20, String? cursor});

  Future<Conversation> createConversation({String? title});

  /// Has the server name a chat that has none. It comes back unchanged when it
  /// already has a name or could not be given one.
  Future<Conversation> nameConversation(String conversationId);

  Future<Conversation> renameConversation({
    required String conversationId,
    required String title,
  });

  Future<void> deleteConversation(String conversationId);

  /// The newest messages, or with [before] the page older than a previous one.
  Future<MessagePage> listMessages(
    String conversationId, {
    int limit = 50,
    String? before,
  });

  Future<SendResult> sendMessage({
    required String conversationId,
    required String content,
    String? idempotencyKey,
    CancelToken? cancel,

    /// A message of the user that this one takes the place of, along with
    /// everything after it.
    String? replaceFrom,
  });

  /// Removes one exchange: the user's message and the reply to it.
  Future<void> deleteMessage(String messageId);

  Future<void> submitFeedback({
    required String messageId,
    required bool helpful,
    bool? sourceCorrect,
  });
}

class HttpCompanionRepository implements CompanionRepository {
  HttpCompanionRepository(this._api);

  final ApiClient _api;
  final Uuid _uuid = const Uuid();

  @override
  Future<ConversationPage> listConversations({
    int limit = 20,
    String? cursor,
  }) async {
    final response = await _api.get(
      '/conversations',
      query: {'limit': limit, 'cursor': ?cursor},
    );
    final pagination = paginationMap(response);
    return ConversationPage(
      dataList(response)
          .whereType<Map<String, dynamic>>()
          .map(Conversation.fromJson)
          .toList(growable: false),
      nextCursor: pagination['has_more'] == true
          ? pagination['next_cursor'] as String?
          : null,
    );
  }

  @override
  Future<Conversation> createConversation({String? title}) async {
    final response = await _api.post(
      '/conversations',
      data: {
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      },
    );
    return Conversation.fromJson(dataMap(response));
  }

  @override
  Future<Conversation> nameConversation(String conversationId) async {
    final response = await _api.post('/conversations/$conversationId/title');
    return Conversation.fromJson(dataMap(response));
  }

  @override
  Future<Conversation> renameConversation({
    required String conversationId,
    required String title,
  }) async {
    final response = await _api.patch(
      '/conversations/$conversationId',
      data: {'title': title.trim()},
    );
    return Conversation.fromJson(dataMap(response));
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    await _api.delete('/conversations/$conversationId');
  }

  @override
  Future<MessagePage> listMessages(
    String conversationId, {
    int limit = 50,
    String? before,
  }) async {
    final response = await _api.get(
      '/conversations/$conversationId/messages',
      query: {'limit': limit, 'before': ?before},
    );
    final pagination = paginationMap(response);
    return MessagePage(
      dataList(response)
          .whereType<Map<String, dynamic>>()
          .map(CompanionMessage.fromJson)
          .toList(growable: false),
      olderCursor: pagination['has_more'] == true
          ? pagination['next_cursor'] as String?
          : null,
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
    final response = await _api.post(
      '/conversations/$conversationId/messages',
      headers: {'Idempotency-Key': idempotencyKey ?? _uuid.v4()},
      data: {'content': content, 'replace_from': ?replaceFrom},
      cancelToken: cancel,
    );
    return SendResult.fromJson(dataMap(response));
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    await _api.delete('/messages/$messageId');
  }

  @override
  Future<void> submitFeedback({
    required String messageId,
    required bool helpful,
    bool? sourceCorrect,
  }) async {
    final payload = <String, dynamic>{'helpful': helpful};
    if (sourceCorrect != null) {
      payload['source_correct'] = sourceCorrect;
    }
    await _api.post('/messages/$messageId/feedback', data: payload);
  }
}

final companionRepositoryProvider = Provider<CompanionRepository>((ref) {
  return HttpCompanionRepository(ref.watch(apiClientProvider));
});
