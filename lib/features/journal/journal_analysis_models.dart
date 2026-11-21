class JournalAnalysisEvidence {
  const JournalAnalysisEvidence({
    required this.sourceType,
    required this.sourceId,
    required this.sourceDate,
    required this.note,
  });

  final String sourceType;
  final String sourceId;
  final String? sourceDate;
  final String note;

  factory JournalAnalysisEvidence.fromJson(Map<String, dynamic> json) {
    return JournalAnalysisEvidence(
      sourceType: json['source_type'] as String? ?? 'journal',
      sourceId: json['source_id'] as String? ?? '',
      sourceDate: json['source_date'] as String?,
      note: json['note'] as String? ?? '',
    );
  }
}

class JournalAnalysis {
  const JournalAnalysis({
    required this.id,
    required this.journalId,
    required this.journalVersion,
    required this.currentJournalVersion,
    required this.stale,
    required this.entryDate,
    required this.summary,
    required this.observation,
    required this.interpretation,
    required this.hypothesis,
    required this.confidence,
    required this.confidenceLabel,
    required this.reflectionQuestion,
    required this.suggestedDirection,
    required this.evidence,
    required this.model,
    required this.promptVersion,
    required this.createdAt,
  });

  final String id;
  final String journalId;
  final int journalVersion;
  final int currentJournalVersion;
  final bool stale;
  final String entryDate;
  final String summary;
  final String observation;
  final String interpretation;
  final String? hypothesis;
  final double confidence;
  final String confidenceLabel;
  final String reflectionQuestion;
  final String suggestedDirection;
  final List<JournalAnalysisEvidence> evidence;
  final String? model;
  final String? promptVersion;
  final DateTime createdAt;

  factory JournalAnalysis.fromJson(Map<String, dynamic> json) {
    final evidence =
        (json['evidence'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(JournalAnalysisEvidence.fromJson)
            .toList(growable: false) ??
        const [];
    return JournalAnalysis(
      id: json['id'] as String? ?? '',
      journalId: json['journal_id'] as String? ?? '',
      journalVersion: (json['journal_version'] as num?)?.toInt() ?? 1,
      currentJournalVersion:
          (json['current_journal_version'] as num?)?.toInt() ?? 1,
      stale: json['stale'] as bool? ?? false,
      entryDate: json['entry_date'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      observation: json['observation'] as String? ?? '',
      interpretation: json['interpretation'] as String? ?? '',
      hypothesis: json['hypothesis'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      confidenceLabel: json['confidence_label'] as String? ?? 'limited',
      reflectionQuestion: json['reflection_question'] as String? ?? '',
      suggestedDirection: json['suggested_direction'] as String? ?? 'accept',
      evidence: evidence,
      model: json['model'] as String?,
      promptVersion: json['prompt_version'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class JournalAnalysisAccepted {
  const JournalAnalysisAccepted({
    required this.jobId,
    required this.retryAfterSeconds,
  });

  final String jobId;
  final int retryAfterSeconds;

  factory JournalAnalysisAccepted.fromJson(Map<String, dynamic> json) {
    return JournalAnalysisAccepted(
      jobId: json['job_id'] as String? ?? '',
      retryAfterSeconds: (json['retry_after_seconds'] as num?)?.toInt() ?? 2,
    );
  }
}

class JournalAnalysisJob {
  const JournalAnalysisJob({
    required this.jobId,
    required this.status,
    required this.outcome,
    required this.analysisId,
    required this.message,
    required this.retryAfterSeconds,
  });

  final String jobId;
  final String status;
  final String? outcome;
  final String? analysisId;
  final String? message;
  final int retryAfterSeconds;

  bool get finished => status == 'completed' || status == 'failed';

  factory JournalAnalysisJob.fromJson(Map<String, dynamic> json) {
    return JournalAnalysisJob(
      jobId: json['job_id'] as String? ?? '',
      status: json['status'] as String? ?? 'queued',
      outcome: json['outcome'] as String?,
      analysisId: json['analysis_id'] as String?,
      message: json['message'] as String?,
      retryAfterSeconds: (json['retry_after_seconds'] as num?)?.toInt() ?? 2,
    );
  }
}
