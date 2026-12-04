// Synthetic data and in-memory repositories for the browser preview only.
// Nothing in lib/main.dart imports this file, so it never ships.
import 'package:intl/intl.dart';

import '../core/auth/auth_models.dart';
import '../core/auth/auth_repository.dart';
import '../core/notifications/notification_service.dart';
import '../features/companion/companion_models.dart';
import '../features/companion/companion_repository.dart';
import '../features/insights/insight_models.dart';
import '../features/insights/insight_repository.dart';
import '../features/journal/journal_analysis_models.dart';
import '../features/journal/journal_analysis_repository.dart';
import '../features/journal/journal_models.dart';
import '../features/journal/journal_repository.dart';
import '../features/memory/memory_models.dart';
import '../features/memory/memory_repository.dart';
import '../features/profile/account_models.dart';
import '../features/profile/account_repository.dart';
import '../features/search/search_models.dart';
import '../features/search/search_repository.dart';

final _now = DateTime.now();
DateTime _ago(int days) => DateTime(_now.year, _now.month, _now.day - days, 21);
String _iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

JournalEntry _entry(
  String id,
  int daysAgo,
  String title,
  String content, {
  String status = 'active',
}) => JournalEntry(
  id: id,
  title: title,
  content: content,
  entryDate: _iso(_ago(daysAgo)),
  status: status,
  version: 1,
  createdAt: _ago(daysAgo),
  updatedAt: _ago(daysAgo),
);

final demoEntries = <JournalEntry>[
  _entry(
    'e1',
    0,
    'Pekan ini berbeda sedikit',
    'Yang menguras: revisi klien yang datang malam-malam.\n'
        'Yang ngebantu: jeda sepuluh menit sebelum membuka HP.\n\n'
        'Aku masih lelah dan belum tahu semua jawabannya, tapi aku lebih cepat '
        'sadar saat mulai menghindar.',
  ),
  _entry(
    'e2',
    2,
    'Belum rapi',
    'Yang muter di kepala: kamar masih berantakan, tidurku belum teratur.\n\n'
        'Kebiasaan lama masih ada, tapi dua email klien akhirnya terbalas.',
  ),
  _entry(
    'e3',
    4,
    'Menunda lagi',
    'Yang menguras: brief baru.\n\nAku sadar aku menghindarinya. Rasanya sama '
        'seperti email klien kemarin: takut hasilnya tidak cukup, lalu '
        'menyalahkan diri. Akhirnya filenya tetap kubuka.',
  ),
  _entry(
    'e4',
    8,
    'Jam satu lagi',
    'Yang aku syukuri: obrolan sama Ibu.\n\nSelesai teleponan aku tetap '
        'scroll sampai jam satu.',
  ),
  _entry(
    'e5',
    11,
    'Rencana Senin',
    'Mau mulai dari satu tugas',
    status: 'draft',
  ),
];

class DemoAuthRepository implements AuthRepository {
  Me _me = Me(
    user: User(
      id: 'demo-user',
      email: 'raka@contoh.test',
      emailVerified: true,
      emailVerifiedAt: _now,
      createdAt: _ago(30),
    ),
    profile: const Profile(
      displayName: 'Raka',
      language: 'id',
      timezone: 'Asia/Jakarta',
      communicationStyle: 'adaptive',
    ),
  );

  @override
  Future<Me> register({
    required String email,
    required String password,
    String? displayName,
  }) async => _me;

  @override
  Future<Me> login({required String email, required String password}) async =>
      _me;

  @override
  Future<Me> me() async => _me;

  @override
  Future<Me> updateProfile({
    required String displayName,
    required String language,
    required String timezone,
    required String communicationStyle,
  }) async => _me = Me(
    user: _me.user,
    profile: Profile(
      displayName: displayName,
      language: language,
      timezone: timezone,
      communicationStyle: communicationStyle,
    ),
  );

  @override
  Future<void> logout() async {}
  @override
  Future<void> deleteAccount(String password) async {}
  @override
  Future<void> requestEmailVerification() async {}
  @override
  Future<void> confirmEmailVerification(String token) async {}
  @override
  Future<void> requestPasswordReset(String email) async {}
  @override
  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {}

  @override
  Future<List<AuthSession>> listSessions() async => [
    AuthSession(
      id: 's1',
      createdAt: _ago(3),
      lastUsedAt: _now,
      expiresAt: _now.add(const Duration(days: 27)),
      revokedAt: null,
      current: true,
    ),
  ];

  @override
  Future<void> revokeSession(String sessionId) async {}
  @override
  Future<void> revokeOtherSessions() async {}
}

class DemoJournalRepository implements JournalRepository {
  final List<JournalEntry> _items = [...demoEntries];

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    final needle = query?.trim().toLowerCase() ?? '';
    final items = _items.where((e) {
      if (status != null && status.isNotEmpty && e.status != status) {
        return false;
      }
      if (from != null && e.entryDate.compareTo(from) < 0) return false;
      if (to != null && e.entryDate.compareTo(to) > 0) return false;
      return needle.isEmpty ||
          '${e.title} ${e.content}'.toLowerCase().contains(needle);
    }).toList()..sort((a, b) => b.entryDate.compareTo(a.entryDate));
    return JournalPage(items: items, nextCursor: null, hasMore: false);
  }

  @override
  Future<JournalEntry> get(String id) async =>
      _items.firstWhere((e) => e.id == id);

  @override
  Future<JournalEntry> create({
    String? title,
    required String content,
    String status = 'active',
    String? entryDate,
    String? idempotencyKey,
  }) async {
    final entry = JournalEntry(
      id: 'new-${_items.length}',
      title: title,
      content: content,
      entryDate: entryDate ?? _iso(_now),
      status: status,
      version: 1,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _items.insert(0, entry);
    return entry;
  }

  @override
  Future<JournalEntry> update({
    required String id,
    required int version,
    String? title,
    required String content,
    required String status,
  }) async {
    final i = _items.indexWhere((e) => e.id == id);
    return _items[i] = _items[i].copyWith(
      title: title,
      content: content,
      status: status,
      version: version + 1,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> delete({required String id, required int version}) async =>
      _items.removeWhere((e) => e.id == id);

  @override
  Future<JournalChangePage> changes({String? cursor, int limit = 100}) async =>
      JournalChangePage(
        items: const [],
        nextCursor: null,
        hasMore: false,
        serverTime: DateTime.now().toUtc(),
      );
}

const _insightTitle = 'Sadar lebih cepat, meski belum berhenti';
const _insightSummary =
    'Dalam tiga catatan pekan ini, kamu menggambarkan pola yang sama: takut '
    'hasilnya tidak cukup, lalu menunda, lalu menyalahkan diri. Bedanya, kamu '
    'makin cepat menyadarinya.';

class DemoInsightRepository implements InsightRepository {
  InsightFeedback _feedback = const InsightFeedback(
    status: 'none',
    note: null,
    updatedAt: null,
  );
  bool _scheduled = false;

  InsightListItem get _item => InsightListItem(
    id: 'i1',
    title: _insightTitle,
    summary: _insightSummary,
    confidence: 0.6,
    confidenceLabel: 'moderate',
    suggestedDirection: 'accept',
    periodStart: _iso(_ago(6)),
    periodEnd: _iso(_now),
    generationType: 'on_demand',
    evidenceCount: 3,
    feedback: _feedback,
    createdAt: _now,
  );

  InsightDetail get _detail => InsightDetail(
    id: 'i1',
    title: _insightTitle,
    summary: _insightSummary,
    observation:
        'Penundaan muncul di tiga catatan, setiap kali ada tugas dari klien.',
    interpretation:
        'Kemungkinan yang kamu hindari bukan tugasnya, melainkan penilaian atas '
        'hasilnya.',
    hypothesis: 'Jeda sepuluh menit mungkin membantu kamu kembali lebih cepat.',
    confidence: 0.6,
    confidenceLabel: 'moderate',
    reflectionQuestion:
        'Di momen apa jeda sepuluh menit paling mungkin kamu coba?',
    suggestedDirection: 'accept',
    periodStart: _iso(_ago(6)),
    periodEnd: _iso(_now),
    generationType: 'on_demand',
    evidence: [
      for (final (id, day, note) in [
        ('e3', 4, 'Menunda brief, lalu tetap membuka file dan menulis.'),
        ('e2', 2, 'Kebiasaan lama masih ada, tapi dua email klien terbalas.'),
        ('e1', 0, 'Lebih cepat sadar, dan mengusulkan jeda sepuluh menit.'),
      ])
        InsightEvidence(
          id: 'ev-$id',
          sourceType: 'journal',
          sourceId: id,
          note: note,
          sourceDate: _ago(day),
          sourceDeleted: false,
        ),
    ],
    feedback: _feedback,
    createdAt: _now,
    updatedAt: _now,
  );

  @override
  Future<InsightPage> list({
    String period = 'all',
    String? cursor,
    int limit = 20,
  }) async => InsightPage(items: [_item], nextCursor: null, hasMore: false);

  @override
  Future<InsightAccepted> request({
    required String period,
    String? startDate,
    String? endDate,
    String? focus,
    String? idempotencyKey,
  }) async => const InsightAccepted(
    jobId: 'job',
    status: 'queued',
    retryAfterSeconds: 1,
  );

  @override
  Future<InsightJob> job(String jobId) async => const InsightJob(
    jobId: 'job',
    status: 'completed',
    outcome: 'generated',
    insightId: 'i1',
    message: null,
    retryAfterSeconds: 1,
  );

  @override
  Future<InsightDetail> get(String id) async => _detail;

  @override
  Future<InsightDetail> feedback({
    required String id,
    required String action,
    String? note,
  }) async {
    _feedback = InsightFeedback(
      status: switch (action) {
        'accept' => 'accepted',
        'reject' => 'rejected',
        _ => 'corrected',
      },
      note: note,
      updatedAt: DateTime.now(),
    );
    return _detail;
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<InsightSchedule> schedule() async => InsightSchedule(
    enabled: _scheduled,
    cadence: _scheduled ? 'weekly' : null,
    timezone: 'Asia/Jakarta',
    nextRunAt: _scheduled ? _now.add(const Duration(days: 7)) : null,
    lastRunAt: null,
    budgetBlocked: false,
    updatedAt: null,
  );

  @override
  Future<InsightSchedule> updateSchedule({
    required bool enabled,
    String? cadence,
  }) {
    _scheduled = enabled;
    return schedule();
  }
}

class DemoCompanionRepository implements CompanionRepository {
  final _conversation = Conversation(
    id: 'c1',
    title: 'Soal menunda',
    createdAt: _ago(1),
    updatedAt: _ago(1),
  );
  late final List<CompanionMessage> _messages = [
    CompanionMessage(
      id: 'm1',
      role: 'user',
      content: 'Kapan biasanya aku mulai menunda?',
      createdAt: _ago(1),
    ),
    CompanionMessage(
      id: 'm2',
      role: 'assistant',
      content:
          'Dari catatanmu, penundaan muncul saat ada tugas klien yang hasilnya '
          'akan dinilai. Ini tafsiran dari tiga catatan, jadi cek lagi apakah '
          'terasa pas.',
      createdAt: _ago(1),
      sources: [
        CompanionSource(
          journalId: 'e3',
          date: _ago(4),
          title: 'Menunda lagi',
          snippet: 'Takut hasilnya tidak cukup, lalu menyalahkan diri.',
        ),
      ],
    ),
  ];

  @override
  Future<List<Conversation>> listConversations({int limit = 20}) async => [
    _conversation,
  ];
  @override
  Future<Conversation> createConversation({String? title}) async =>
      _conversation;
  @override
  Future<Conversation> renameConversation({
    required String conversationId,
    required String title,
  }) async => _conversation;
  @override
  Future<void> deleteConversation(String conversationId) async {}
  @override
  Future<List<CompanionMessage>> listMessages(
    String conversationId, {
    int limit = 50,
  }) async => [..._messages];

  @override
  Future<SendResult> sendMessage({
    required String conversationId,
    required String content,
    String? idempotencyKey,
  }) async {
    final user = CompanionMessage(
      id: 'u${_messages.length}',
      role: 'user',
      content: content,
      createdAt: DateTime.now(),
    );
    final reply = CompanionMessage(
      id: 'a${_messages.length}',
      role: 'assistant',
      content: 'Ini balasan contoh. Di mode demo tidak ada AI yang dipanggil.',
      createdAt: DateTime.now(),
    );
    _messages.addAll([user, reply]);
    return SendResult(userMessage: user, assistantMessage: reply);
  }

  @override
  Future<void> submitFeedback({
    required String messageId,
    required bool helpful,
    bool? sourceCorrect,
  }) async {}
}

class DemoMemoryRepository implements MemoryRepository {
  bool _granted = true;

  static MemoryDetail _memory(
    String id,
    String content,
    String category,
    String status,
  ) => MemoryDetail(
    id: id,
    content: content,
    category: category,
    sensitivity: 'normal',
    status: status,
    confidence: 0.7,
    sourceCount: 1,
    supersedesMemoryId: null,
    lastConfirmedAt: null,
    createdAt: _ago(5),
    updatedAt: _ago(5),
    sources: [
      MemorySource(
        id: 'src-$id',
        sourceType: 'journal',
        sourceId: 'e3',
        sourceDate: _ago(4),
        excerpt: 'Rasanya sama seperti email klien kemarin.',
        sourceDeleted: false,
      ),
    ],
    conflictsWith: const [],
  );

  final _items = [
    _memory(
      'k1',
      'Sering menunda tugas yang akan dinilai klien.',
      'pattern',
      'active',
    ),
    _memory('k2', 'Ingin mulai dari jeda sepuluh menit.', 'goal', 'candidate'),
    _memory(
      'k3',
      'Obrolan dengan Ibu terasa menenangkan.',
      'relationship',
      'active',
    ),
  ];

  @override
  Future<MemoryPage> list({
    String status = 'all',
    String? category,
    String? cursor,
    int limit = 20,
  }) async => MemoryPage(
    items: _items.where((m) => status == 'all' || m.status == status).toList(),
    nextCursor: null,
    hasMore: false,
  );

  @override
  Future<MemoryDetail> get(String id) async =>
      _items.firstWhere((m) => m.id == id);
  @override
  Future<MemoryDetail> feedback({
    required String id,
    required String action,
    String? correctedContent,
  }) => get(id);
  @override
  Future<void> delete(String id) async {}
  @override
  Future<MemoryConsent> consent() async => MemoryConsent(
    granted: _granted,
    grantedAt: _ago(10),
    revokedAt: null,
    updatedAt: _ago(10),
  );
  @override
  Future<MemoryConsent> updateConsent(bool granted) {
    _granted = granted;
    return consent();
  }
}

class DemoSearchRepository implements SearchRepository {
  @override
  Future<SearchResponse> search({
    required String query,
    List<String> types = const [],
    int limit = 10,
  }) async {
    final needle = query.toLowerCase();
    final results = [
      for (final e in demoEntries)
        if ('${e.title} ${e.content}'.toLowerCase().contains(needle))
          SearchResult(
            type: 'journal',
            id: e.id,
            parentId: null,
            title: e.title,
            snippet: e.excerpt,
            date: e.entryDate,
            status: e.status,
            sensitivity: null,
            score: 1,
          ),
    ];
    return SearchResponse(
      query: query,
      results: results,
      counts: {'journal': results.length},
      limit: limit,
    );
  }
}

class DemoAccountRepository implements AccountRepository {
  PrivacyPreferences _privacy = PrivacyPreferences(
    aiContextMode: 'journals_and_memories',
    memoryExtractionEnabled: true,
    sensitiveMemoryGranted: false,
    adultConfirmed: true,
    termsVersion: '1',
    privacyVersion: '1',
    updatedAt: _now,
  );

  @override
  Future<PrivacyPreferences> privacy() async => _privacy;
  @override
  Future<PrivacyPreferences> updatePrivacy({
    String? aiContextMode,
    bool? memoryExtractionEnabled,
  }) async => _privacy = PrivacyPreferences(
    aiContextMode: aiContextMode ?? _privacy.aiContextMode,
    memoryExtractionEnabled:
        memoryExtractionEnabled ?? _privacy.memoryExtractionEnabled,
    sensitiveMemoryGranted: _privacy.sensitiveMemoryGranted,
    adultConfirmed: true,
    termsVersion: '1',
    privacyVersion: '1',
    updatedAt: DateTime.now(),
  );
  @override
  Future<PrivacyPreferences> acceptConsents({
    required bool adultConfirmed,
    required String termsVersion,
    required String privacyVersion,
  }) async => _privacy;
  @override
  Future<Entitlement> entitlement() async => Entitlement(
    plan: 'free',
    status: 'active',
    currentPeriodEnd: null,
    updatedAt: _now,
  );
  @override
  Future<String> exportData() async => '{}';
}

class DemoAnalysisRepository implements JournalAnalysisRepository {
  @override
  Future<JournalAnalysis?> get(String journalId) async => JournalAnalysis(
    id: 'a1',
    journalId: journalId,
    journalVersion: 1,
    currentJournalVersion: 1,
    stale: false,
    entryDate: _iso(_now),
    summary: 'Catatan ini bercerita tentang lelah dan satu hal yang membantu.',
    observation: 'Kamu menyebut revisi malam hari sebagai yang menguras.',
    interpretation: 'Jeda sebelum membuka HP mungkin memberi ruang bernapas.',
    hypothesis: null,
    confidence: 0.5,
    confidenceLabel: 'limited',
    reflectionQuestion: 'Kapan jeda itu paling mudah kamu lakukan?',
    suggestedDirection: 'accept',
    evidence: const [],
    model: null,
    promptVersion: null,
    createdAt: _now,
  );
  @override
  Future<JournalAnalysisAccepted> request(
    String journalId, {
    String? idempotencyKey,
  }) async =>
      const JournalAnalysisAccepted(jobId: 'a-job', retryAfterSeconds: 1);
  @override
  Future<JournalAnalysisJob> job(String jobId) async =>
      const JournalAnalysisJob(
        jobId: 'a-job',
        status: 'completed',
        outcome: 'generated',
        analysisId: 'a1',
        message: null,
        retryAfterSeconds: 1,
      );
  @override
  Future<void> delete(String journalId) async {}
}

class DemoNotificationService implements NotificationService {
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> scheduleInsightReminder({
    required DateTime at,
    required String cadence,
  }) async {}
  @override
  Future<void> cancelInsightReminder() async {}

  @override
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {}

  @override
  Future<void> cancelDailyReminder() async {}
}
