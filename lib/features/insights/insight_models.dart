import '../companion/companion_models.dart';

class InsightFeedback {
  const InsightFeedback({
    required this.status,
    required this.note,
    required this.updatedAt,
  });

  final String status;
  final String? note;
  final DateTime? updatedAt;

  factory InsightFeedback.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const InsightFeedback(status: 'none', note: null, updatedAt: null);
    }
    return InsightFeedback(
      status: json['status'] as String? ?? 'none',
      note: json['note'] as String?,
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }
}

class InsightEvidence {
  const InsightEvidence({
    required this.id,
    required this.sourceType,
    required this.sourceId,
    required this.note,
    required this.sourceDate,
    required this.sourceDeleted,
  });

  final String id;
  final String sourceType;
  final String sourceId;
  final String note;
  final DateTime? sourceDate;
  final bool sourceDeleted;

  factory InsightEvidence.fromJson(Map<String, dynamic> json) {
    return InsightEvidence(
      id: json['id'] as String? ?? '',
      sourceType: json['source_type'] as String? ?? 'journal',
      sourceId: json['source_id'] as String? ?? '',
      note: json['note'] as String? ?? '',
      sourceDate: DateTime.tryParse(json['source_date'] as String? ?? ''),
      sourceDeleted: json['source_deleted'] as bool? ?? false,
    );
  }
}

class InsightListItem {
  const InsightListItem({
    required this.id,
    required this.title,
    required this.summary,
    required this.confidence,
    required this.confidenceLabel,
    required this.suggestedDirection,
    required this.periodStart,
    required this.periodEnd,
    required this.generationType,
    required this.evidenceCount,
    required this.feedback,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String summary;
  final double confidence;
  final String confidenceLabel;
  final String suggestedDirection;
  final String? periodStart;
  final String? periodEnd;
  final String generationType;
  final int evidenceCount;
  final InsightFeedback feedback;
  final DateTime createdAt;

  factory InsightListItem.fromJson(Map<String, dynamic> json) {
    return InsightListItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      confidenceLabel: json['confidence_label'] as String? ?? 'limited',
      suggestedDirection: json['suggested_direction'] as String? ?? 'accept',
      periodStart: json['period_start'] as String?,
      periodEnd: json['period_end'] as String?,
      generationType: json['generation_type'] as String? ?? 'on_demand',
      evidenceCount: (json['evidence_count'] as num?)?.toInt() ?? 0,
      feedback: InsightFeedback.fromJson(
        json['feedback'] as Map<String, dynamic>?,
      ),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class InsightLens {
  const InsightLens({required this.text, this.references = const []});

  final String text;
  final List<CompanionReference> references;

  factory InsightLens.fromJson(Map<String, dynamic> json) {
    return InsightLens(
      text: json['text'] as String? ?? '',
      references:
          (json['references'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(CompanionReference.fromJson)
              .toList(growable: false) ??
          const [],
    );
  }
}

class InsightDetail {
  const InsightDetail({
    required this.id,
    required this.title,
    required this.summary,
    required this.observation,
    required this.interpretation,
    required this.hypothesis,
    required this.confidence,
    required this.confidenceLabel,
    required this.reflectionQuestion,
    required this.suggestedDirection,
    this.efforts = const [],
    this.lens,
    required this.periodStart,
    required this.periodEnd,
    required this.generationType,
    required this.evidence,
    required this.feedback,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String summary;
  final String observation;
  final String interpretation;
  final String? hypothesis;
  final double confidence;
  final String confidenceLabel;
  final String reflectionQuestion;
  final String suggestedDirection;

  /// Small things to try. Empty for older insights.
  final List<String> efforts;

  /// The theory behind the insight, when one was found.
  final InsightLens? lens;
  final String? periodStart;
  final String? periodEnd;
  final String generationType;
  final List<InsightEvidence> evidence;
  final InsightFeedback feedback;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory InsightDetail.fromJson(Map<String, dynamic> json) {
    final evidence =
        (json['evidence'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(InsightEvidence.fromJson)
            .toList(growable: false) ??
        const [];
    return InsightDetail(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      observation: json['observation'] as String? ?? '',
      interpretation: json['interpretation'] as String? ?? '',
      hypothesis: json['hypothesis'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      confidenceLabel: json['confidence_label'] as String? ?? 'limited',
      reflectionQuestion: json['reflection_question'] as String? ?? '',
      suggestedDirection: json['suggested_direction'] as String? ?? 'accept',
      efforts:
          (json['efforts'] as List?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const [],
      lens: json['lens'] is Map<String, dynamic>
          ? InsightLens.fromJson(json['lens'] as Map<String, dynamic>)
          : null,
      periodStart: json['period_start'] as String?,
      periodEnd: json['period_end'] as String?,
      generationType: json['generation_type'] as String? ?? 'on_demand',
      evidence: evidence,
      feedback: InsightFeedback.fromJson(
        json['feedback'] as Map<String, dynamic>?,
      ),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class InsightPage {
  const InsightPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<InsightListItem> items;
  final String? nextCursor;
  final bool hasMore;
}

class InsightJob {
  const InsightJob({
    required this.jobId,
    required this.status,
    required this.outcome,
    required this.insightId,
    required this.message,
    required this.retryAfterSeconds,
  });

  final String jobId;
  final String status;
  final String? outcome;
  final String? insightId;
  final String? message;
  final int retryAfterSeconds;

  bool get finished => status == 'completed' || status == 'failed';

  factory InsightJob.fromJson(Map<String, dynamic> json) {
    return InsightJob(
      jobId: json['job_id'] as String? ?? '',
      status: json['status'] as String? ?? 'queued',
      outcome: json['outcome'] as String?,
      insightId: json['insight_id'] as String?,
      message: json['message'] as String?,
      retryAfterSeconds: (json['retry_after_seconds'] as num?)?.toInt() ?? 2,
    );
  }
}

class InsightAccepted {
  const InsightAccepted({
    required this.jobId,
    required this.status,
    required this.retryAfterSeconds,
  });

  final String jobId;
  final String status;
  final int retryAfterSeconds;

  factory InsightAccepted.fromJson(Map<String, dynamic> json) {
    return InsightAccepted(
      jobId: json['job_id'] as String? ?? '',
      status: json['status'] as String? ?? 'queued',
      retryAfterSeconds: (json['retry_after_seconds'] as num?)?.toInt() ?? 2,
    );
  }
}

class InsightSchedule {
  const InsightSchedule({
    required this.enabled,
    required this.cadence,
    required this.timezone,
    required this.nextRunAt,
    required this.lastRunAt,
    required this.budgetBlocked,
    required this.updatedAt,
  });

  final bool enabled;
  final String? cadence;
  final String timezone;
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;
  final bool budgetBlocked;
  final DateTime? updatedAt;

  factory InsightSchedule.fromJson(Map<String, dynamic> json) {
    return InsightSchedule(
      enabled: json['enabled'] as bool? ?? false,
      cadence: json['cadence'] as String?,
      timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
      nextRunAt: DateTime.tryParse(json['next_run_at'] as String? ?? ''),
      lastRunAt: DateTime.tryParse(json['last_run_at'] as String? ?? ''),
      budgetBlocked: json['budget_blocked'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }
}
