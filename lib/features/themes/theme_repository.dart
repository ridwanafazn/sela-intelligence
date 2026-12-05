import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'theme_models.dart';

abstract class ThemeRepository {
  Future<ThemeOverview> overview({DateTime? from, DateTime? to});

  Future<ThemeDetail> get(String id);

  Future<List<ThemeRef>> forJournal(String journalId);

  Future<void> add(String journalId, String name);

  Future<void> remove(String journalId, String themeId);

  Future<void> rename(String id, String name);

  Future<void> merge(String id, String intoId);

  Future<void> delete(String id);
}

class HttpThemeRepository implements ThemeRepository {
  HttpThemeRepository(this._api);

  final ApiClient _api;

  static String _day(DateTime value) => DateFormat('yyyy-MM-dd').format(value);

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async {
    try {
      final response = await _api.get(
        '/themes',
        query: {
          if (from != null) 'from': _day(from),
          if (to != null) 'to': _day(to),
        },
      );
      return ThemeOverview.fromJson(dataMap(response));
    } on ApiException catch (error) {
      if (error.statusCode == 404) return ThemeOverview.unsupported;
      rethrow;
    }
  }

  @override
  Future<ThemeDetail> get(String id) async =>
      ThemeDetail.fromJson(dataMap(await _api.get('/themes/$id')));

  @override
  Future<List<ThemeRef>> forJournal(String journalId) async {
    final response = await _api.get('/journals/$journalId/themes');
    return dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(ThemeRef.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> add(String journalId, String name) async {
    await _api.post('/journals/$journalId/themes', data: {'name': name});
  }

  @override
  Future<void> remove(String journalId, String themeId) async {
    await _api.delete('/journals/$journalId/themes/$themeId');
  }

  @override
  Future<void> rename(String id, String name) async {
    await _api.patch('/themes/$id', data: {'name': name});
  }

  @override
  Future<void> merge(String id, String intoId) async {
    await _api.post('/themes/$id/merge', data: {'into_theme_id': intoId});
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete('/themes/$id');
  }
}

final themeRepositoryProvider = Provider<ThemeRepository>(
  (ref) => HttpThemeRepository(ref.watch(apiClientProvider)),
);

/// False for a server that predates themes, and whenever that cannot be asked.
final themeSupportProvider = FutureProvider.autoDispose<bool>((ref) async {
  final today = DateTime.now();
  try {
    final overview = await ref
        .watch(themeRepositoryProvider)
        .overview(from: today, to: today);
    return overview.supported;
  } catch (_) {
    return false;
  }
});
