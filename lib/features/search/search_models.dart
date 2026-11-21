class SearchResult {
  const SearchResult({
    required this.type,
    required this.id,
    required this.parentId,
    required this.title,
    required this.snippet,
    required this.date,
    required this.status,
    required this.sensitivity,
    required this.score,
  });

  final String type;
  final String id;
  final String? parentId;
  final String? title;
  final String snippet;
  final String date;
  final String? status;
  final String? sensitivity;
  final double score;

  String get displayTitle {
    final value = title?.trim();
    if (value != null && value.isNotEmpty) {
      return value;
    }
    return switch (type) {
      'memory' => 'Memory',
      'analysis' => 'Analisis jurnal',
      _ => 'Tanpa judul',
    };
  }

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      type: json['type'] as String? ?? 'journal',
      id: json['id'] as String? ?? '',
      parentId: json['parent_id'] as String?,
      title: json['title'] as String?,
      snippet: json['snippet'] as String? ?? '',
      date: json['date'] as String? ?? '',
      status: json['status'] as String?,
      sensitivity: json['sensitivity'] as String?,
      score: (json['score'] as num?)?.toDouble() ?? 0,
    );
  }
}

class SearchResponse {
  const SearchResponse({
    required this.query,
    required this.results,
    required this.counts,
    required this.limit,
  });

  final String query;
  final List<SearchResult> results;
  final Map<String, int> counts;
  final int limit;

  factory SearchResponse.fromJson(Map<String, dynamic> json) {
    final results =
        (json['results'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(SearchResult.fromJson)
            .toList(growable: false) ??
        const [];
    final countsJson = json['counts'];
    final counts = <String, int>{};
    if (countsJson is Map) {
      countsJson.forEach((key, value) {
        if (key is String && value is num) {
          counts[key] = value.toInt();
        }
      });
    }
    return SearchResponse(
      query: json['query'] as String? ?? '',
      results: results,
      counts: counts,
      limit: (json['limit'] as num?)?.toInt() ?? 10,
    );
  }
}
