import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'journal_revision.dart';
import 'offline_journal_repository.dart';

/// Saves one old entry pasted in as published, and tells the open lists. The
/// same [idempotencyKey] sent twice makes one entry, so a retry after a dropped
/// answer never doubles it.
final savePastedEntryProvider =
    Provider.autoDispose<
      Future<void> Function({
        required String content,
        required String entryDate,
        required String idempotencyKey,
      })
    >(
      (ref) =>
          ({
            required content,
            required entryDate,
            required idempotencyKey,
          }) async {
            await ref
                .read(journalRepositoryProvider)
                .create(
                  content: content,
                  status: 'active',
                  entryDate: entryDate,
                  idempotencyKey: idempotencyKey,
                );
            ref.read(journalRevisionProvider.notifier).bump();
          },
    );
