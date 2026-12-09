import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'journal_models.dart';
import 'offline_journal_repository.dart';

/// The entries of one month, for the calendar. [error] is why they could not
/// be read; the screen shows it with a retry.
class JournalMonth {
  const JournalMonth({this.entries = const [], this.error});

  final List<JournalEntry> entries;
  final String? error;
}

/// Per month (the first day, time of day zero), dropped when the calendar moves
/// on or closes, so the next person to sign in never sees the last one's days.
final journalMonthProvider = FutureProvider.autoDispose
    .family<JournalMonth, DateTime>((ref, month) async {
      String key(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
      final first = DateTime(month.year, month.month, 1);
      final last = DateTime(month.year, month.month + 1, 0);
      try {
        final page = await ref
            .read(journalRepositoryProvider)
            .list(from: key(first), to: key(last), limit: 100);
        return JournalMonth(entries: page.items);
      } on ApiException catch (error) {
        if (error.isUnauthenticated) {
          await ref.read(authControllerProvider.notifier).expireSession();
        }
        return JournalMonth(error: error.userMessage);
      } catch (_) {
        return const JournalMonth(error: 'Tidak bisa memuat kalender jurnal.');
      }
    });
