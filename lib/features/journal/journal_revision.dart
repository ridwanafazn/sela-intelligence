import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Counts changes to entries or their themes, so open lists know to reload
/// whichever screen made the change.
final journalRevisionProvider = NotifierProvider<JournalRevision, int>(
  JournalRevision.new,
);

class JournalRevision extends Notifier<int> {
  @override
  int build() => 0;

  /// Safe to call after the app itself has been torn down.
  void bump() {
    if (ref.mounted) state++;
  }
}
