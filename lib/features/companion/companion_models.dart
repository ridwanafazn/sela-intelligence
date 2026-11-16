class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? title;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayTitle {
    final value = title?.trim();
    return value == null || value.isEmpty ? 'Percakapan' : value;
  }

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] as String? ?? '',
      title: json['title'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class CompanionMessage {
  const CompanionMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == 'user';

  factory CompanionMessage.fromJson(Map<String, dynamic> json) {
    return CompanionMessage(
      id: json['id'] as String? ?? '',
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class SendResult {
  const SendResult({required this.userMessage, required this.assistantMessage});

  final CompanionMessage userMessage;
  final CompanionMessage assistantMessage;

  factory SendResult.fromJson(Map<String, dynamic> json) {
    final user = json['user_message'];
    final assistant = json['assistant_message'];
    if (user is! Map<String, dynamic> || assistant is! Map<String, dynamic>) {
      throw const FormatException('Invalid send payload');
    }
    return SendResult(
      userMessage: CompanionMessage.fromJson(user),
      assistantMessage: CompanionMessage.fromJson(assistant),
    );
  }
}
