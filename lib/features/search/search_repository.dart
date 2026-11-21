import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/providers.dart';
import 'search_models.dart';

abstract class SearchRepository {
  Future<SearchResponse> search({
    required String query,
    List<String> types = const [],
    int limit = 10,
  });
}

class HttpSearchRepository implements SearchRepository {
  HttpSearchRepository(this._api);

  final ApiClient _api;

  @override
  Future<SearchResponse> search({
    required String query,
    List<String> types = const [],
    int limit = 10,
  }) async {
    final response = await _api.get(
      '/search',
      query: {
        'q': query.trim(),
        'limit': limit,
        if (types.isNotEmpty) 'types': types.join(','),
      },
    );
    return SearchResponse.fromJson(dataMap(response));
  }
}

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return HttpSearchRepository(ref.watch(apiClientProvider));
});
