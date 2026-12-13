import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'companion_models.dart';

abstract class CompanionRepository {
  Future<List<Conversation>> listConversations({int limit = 20});

  Future<Conversation> createConversation({String? title});

  Future<Conversation> renameConversation({
    required String conversationId,
    required String title,
  });

  Future<void> deleteConversation(String conversationId);

  Future<List<CompanionMessage>> listMessages(
    String conversationId, {
    int limit = 50,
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
  Future<List<Conversation>> listConversations({int limit = 20}) async {
    final response = await _api.get('/conversations', query: {'limit': limit});
    return dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(Conversation.fromJson)
        .toList(growable: false);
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
  Future<List<CompanionMessage>> listMessages(
    String conversationId, {
    int limit = 50,
  }) async {
    final response = await _api.get(
      '/conversations/$conversationId/messages',
      query: {'limit': limit},
    );
    return dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(CompanionMessage.fromJson)
        .toList(growable: false);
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
