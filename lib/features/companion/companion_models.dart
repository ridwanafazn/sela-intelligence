class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.preview,
  });

  final String id;
  final String? title;

  /// The start of the person's first message. Sent with the list only.
  final String? preview;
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
      preview: json['preview'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class CompanionSource {
  const CompanionSource({
    required this.journalId,
    required this.date,
    required this.title,
    required this.snippet,
  });

  final String journalId;
  final DateTime? date;
  final String? title;
  final String snippet;

  String get displayTitle {
    final value = title?.trim();
    return value == null || value.isEmpty ? 'Catatan jurnal' : value;
  }

  factory CompanionSource.fromJson(Map<String, dynamic> json) {
    return CompanionSource(
      journalId: json['journal_id'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? ''),
      title: json['title'] as String?,
      snippet: json['snippet'] as String? ?? '',
    );
  }
}

class CompanionMessage {
  const CompanionMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.sources = const [],
    this.references = const [],
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;
  final List<CompanionSource> sources;

  /// Published material found when the message asked why.
  final List<CompanionReference> references;

  bool get isUser => role == 'user';
  bool get hasSources => sources.isNotEmpty;
  bool get hasReferences => references.isNotEmpty;

  factory CompanionMessage.fromJson(Map<String, dynamic> json) {
    final rawSources = json['sources'];
    final rawReferences = json['references'];
    return CompanionMessage(
      id: json['id'] as String? ?? '',
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      sources: rawSources is List
          ? rawSources
                .whereType<Map<String, dynamic>>()
                .map(CompanionSource.fromJson)
                .toList(growable: false)
          : const [],
      references: rawReferences is List
          ? rawReferences
                .whereType<Map<String, dynamic>>()
                .map(CompanionReference.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

/// Published material offered next to a reply.
class CompanionReference {
  const CompanionReference({
    required this.title,
    required this.url,
    this.authors,
    this.year,
  });

  final String title;
  final String url;
  final String? authors;
  final int? year;

  /// "Authors · year", leaving out what is unknown.
  String get byline => [?authors, ?year].join(' · ');

  factory CompanionReference.fromJson(Map<String, dynamic> json) {
    return CompanionReference(
      title: json['title'] as String? ?? '',
      url: json['url'] as String? ?? '',
      authors: json['authors'] as String?,
      year: (json['year'] as num?)?.toInt(),
    );
  }
}

/// A run of messages, oldest first.
class ConversationPage {
  const ConversationPage(this.items, {this.nextCursor});

  final List<Conversation> items;

  /// Set while the server holds more chats.
  final String? nextCursor;
}

class MessagePage {
  const MessagePage(this.items, {this.olderCursor});

  final List<CompanionMessage> items;

  /// Asks the server for the messages before these; null when there are none.
  final String? olderCursor;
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
