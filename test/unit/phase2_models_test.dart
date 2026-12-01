import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/companion/companion_models.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/journal/journal_analysis_models.dart';
import 'package:sela/features/memory/memory_models.dart';
import 'package:sela/features/profile/account_models.dart';
import 'package:sela/features/search/search_models.dart';

void main() {
  test('CompanionMessage parses journal sources', () {
    final message = CompanionMessage.fromJson({
      'id': 'msg1',
      'role': 'assistant',
      'content': 'Kopi.',
      'created_at': '2026-12-01T10:00:00Z',
      'sources': [
        {
          'journal_id': 'j1',
          'date': '2026-05-27',
          'title': 'Tidur membaik',
          'snippet': 'Aku mencoba mengurangi layar sebelum tidur.',
        },
      ],
    });

    expect(message.hasSources, isTrue);
    expect(message.sources.single.journalId, 'j1');
    expect(message.sources.single.displayTitle, 'Tidur membaik');
    expect(message.sources.single.snippet, contains('mengurangi layar'));
  });

  test('CompanionMessage without sources stays empty', () {
    final message = CompanionMessage.fromJson({
      'id': 'msg2',
      'role': 'assistant',
      'content': 'Halo.',
      'created_at': '2026-12-01T10:00:00Z',
    });

    expect(message.hasSources, isFalse);
    expect(message.sources, isEmpty);
  });

  test('MemoryDetail parses sources and conflicts', () {
    final detail = MemoryDetail.fromJson({
      'id': 'm1',
      'content': 'The user values quiet mornings.',
      'category': 'routine',
      'sensitivity': 'normal',
      'status': 'active',
      'confidence': 0.82,
      'source_count': 2,
      'supersedes_memory_id': null,
      'last_confirmed_at': null,
      'created_at': '2026-11-21T10:00:00Z',
      'updated_at': '2026-11-21T10:00:00Z',
      'sources': [
        {
          'id': 's1',
          'source_type': 'journal',
          'source_id': 'j1',
          'source_date': '2026-11-20T10:00:00Z',
          'excerpt': 'Quiet mornings help.',
          'source_deleted': false,
        },
      ],
      'conflicts_with': ['m2'],
    });

    expect(detail.content, 'The user values quiet mornings.');
    expect(detail.sources.single.sourceType, 'journal');
    expect(detail.conflictsWith.single, 'm2');
    expect(detail.sourceCount, 2);
  });

  test('InsightDetail parses evidence and feedback', () {
    final insight = InsightDetail.fromJson({
      'id': 'i1',
      'title': 'Quiet focus',
      'summary': 'Quiet mornings support focus.',
      'observation': 'The entry links quiet mornings and focus.',
      'interpretation': 'Protecting mornings may help.',
      'hypothesis': 'A protected morning improves focus.',
      'confidence': 0.71,
      'confidence_label': 'moderate',
      'reflection_question': 'What protects your morning?',
      'suggested_direction': 'maintain',
      'period_start': '2026-11-01',
      'period_end': '2026-11-21',
      'generation_type': 'on_demand',
      'evidence': [
        {
          'id': 'e1',
          'source_type': 'journal',
          'source_id': 'j1',
          'note': 'The entry connects quiet and focus.',
          'source_date': '2026-11-20T10:00:00Z',
          'source_deleted': false,
        },
      ],
      'feedback': {
        'status': 'confirmed',
        'note': null,
        'updated_at': '2026-11-21T10:00:00Z',
      },
      'created_at': '2026-11-21T10:00:00Z',
      'updated_at': '2026-11-21T10:00:00Z',
    });

    expect(insight.confidenceLabel, 'moderate');
    expect(insight.evidence.single.sourceType, 'journal');
    expect(insight.feedback.status, 'confirmed');
  });

  test('JournalAnalysis parses stale state and evidence', () {
    final analysis = JournalAnalysis.fromJson({
      'id': 'a1',
      'journal_id': 'j1',
      'journal_version': 1,
      'current_journal_version': 2,
      'stale': true,
      'entry_date': '2026-11-20',
      'summary': 'Quiet mornings support focus.',
      'observation': 'The entry mentions quiet mornings.',
      'interpretation': 'Focus may follow rest.',
      'hypothesis': null,
      'confidence': 0.65,
      'confidence_label': 'moderate',
      'reflection_question': 'What would protect this?',
      'suggested_direction': 'maintain',
      'evidence': [
        {
          'source_type': 'journal',
          'source_id': 'j1',
          'source_date': '2026-11-20',
          'note': 'The entry connects quiet and focus.',
        },
      ],
      'model': 'fake-chat',
      'prompt_version': 'journal_analysis/v1',
      'created_at': '2026-11-21T10:00:00Z',
    });

    expect(analysis.stale, isTrue);
    expect(analysis.currentJournalVersion, 2);
    expect(analysis.evidence.single.note, contains('quiet'));
  });

  test('SearchResponse parses counts and results', () {
    final response = SearchResponse.fromJson({
      'query': 'quasar',
      'limit': 10,
      'counts': {'journals': 1, 'memories': 0, 'insights': 1, 'analyses': 0},
      'results': [
        {
          'type': 'journal',
          'id': 'j1',
          'parent_id': null,
          'title': 'Quasar planning',
          'snippet': 'I spent the afternoon on quasar planning.',
          'date': '2026-11-21',
          'status': 'active',
          'sensitivity': null,
          'score': 0.42,
        },
      ],
    });

    expect(response.counts['journals'], 1);
    expect(response.results.single.type, 'journal');
    expect(response.results.single.displayTitle, 'Quasar planning');
  });

  test('PrivacyPreferences and Entitlement parse', () {
    final privacy = PrivacyPreferences.fromJson({
      'ai_context_mode': 'journals',
      'memory_extraction_enabled': false,
      'sensitive_memory_granted': true,
      'adult_confirmed': true,
      'terms_version': '2026-11-21',
      'privacy_version': '2026-11-21',
      'updated_at': '2026-11-21T10:00:00Z',
    });
    final entitlement = Entitlement.fromJson({
      'plan': 'premium',
      'status': 'active',
      'current_period_end': '2026-12-21T10:00:00Z',
      'updated_at': '2026-11-21T10:00:00Z',
    });

    expect(privacy.aiContextMode, 'journals');
    expect(privacy.memoryExtractionEnabled, isFalse);
    expect(entitlement.isPremium, isTrue);
  });

  test('InsightJob and AnalysisJob expose finished state', () {
    final insightJob = InsightJob.fromJson({
      'job_id': 'job1',
      'status': 'completed',
      'outcome': 'insight_created',
      'insight_id': 'i1',
      'message': null,
      'retry_after_seconds': 1,
    });
    final analysisJob = JournalAnalysisJob.fromJson({
      'job_id': 'job2',
      'status': 'completed',
      'outcome': 'analysis_created',
      'analysis_id': 'a1',
      'message': null,
      'retry_after_seconds': 1,
    });

    expect(insightJob.finished, isTrue);
    expect(insightJob.insightId, 'i1');
    expect(analysisJob.finished, isTrue);
    expect(analysisJob.analysisId, 'a1');
  });
}
