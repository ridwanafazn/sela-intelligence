import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_journal_store.dart';
import 'local_journal_store_factory.dart';

final localJournalStoreProvider = Provider<LocalJournalStore>((ref) {
  final store = createJournalStore();
  ref.onDispose(store.dispose);
  return store;
});
