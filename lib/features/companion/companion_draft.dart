import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A message another screen suggests for the composer. It is only filled in,
/// never sent for the user.
final companionDraftProvider = NotifierProvider<CompanionDraft, String?>(
  CompanionDraft.new,
);

class CompanionDraft extends Notifier<String?> {
  @override
  String? build() => null;

  void suggest(String text) => state = text;

  void clear() => state = null;
}
