/// Something small the user chose to try. No counts and no streaks.
class SavedStep {
  const SavedStep({
    required this.id,
    required this.text,
    required this.status,
    required this.note,
    required this.due,
    required this.createdAt,
  });

  final String id;
  final String text;

  /// 'open', 'done', or 'dropped'.
  final String status;
  final String? note;

  /// The server says it is time to ask how it went.
  final bool due;
  final DateTime createdAt;

  bool get isOpen => status == 'open';

  factory SavedStep.fromJson(Map<String, dynamic> json) => SavedStep(
    id: json['id'] as String? ?? '',
    text: json['text'] as String? ?? '',
    status: json['status'] as String? ?? 'open',
    note: json['note'] as String?,
    due: json['due'] as bool? ?? false,
    createdAt:
        DateTime.tryParse(json['created_at'] as String? ?? '') ??
        DateTime.now(),
  );
}
