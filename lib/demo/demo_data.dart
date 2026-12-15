// Synthetic data and in-memory repositories for the browser preview only.
// Nothing in lib/main.dart imports this file, so it never ships.
import 'package:dio/dio.dart' show CancelToken;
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
import '../features/steps/step_models.dart';
import '../features/steps/step_repository.dart';
import '../features/timeline/timeline_models.dart';
import '../features/timeline/timeline_repository.dart';
import '../features/themes/theme_models.dart';
import '../features/themes/theme_repository.dart';
import '../features/trackers/tracker_models.dart';
import '../features/trackers/tracker_repository.dart';

final _now = DateTime.now();
DateTime _ago(int days) => DateTime(_now.year, _now.month, _now.day - days, 21);
String _iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

// Entry dates count back from yesterday, so the newest one reads as recent.
DateTime _day(int daysAgo) => _ago(daysAgo + 1);

JournalEntry _written(
  String id,
  int daysAgo,
  String title,
  String content, {
  String status = 'active',
}) => JournalEntry(
  id: id,
  title: title,
  content: content,
  entryDate: _iso(_day(daysAgo)),
  status: status,
  version: 1,
  createdAt: _day(daysAgo),
  updatedAt: _day(daysAgo),
);

final demoEntries = <JournalEntry>[
  _written(
    'e1',
    0,
    'Pekan ini berbeda sedikit',
    'Revisi klien yang datang malam-malam.\n\n'
        'Aku balas satu per satu, lalu susah tidur. Bedanya, kali ini aku '
        'sadar lebih cepat.',
  ),
  _written(
    'e2',
    1,
    'Belum rapi',
    'Kamar masih berantakan, tidurku juga.\n\n'
        'Dua email klien akhirnya terbalas.',
  ),
  _written(
    'e14',
    2,
    'Hari biasa',
    'Hari ini nggak ada apa-apa. Cuma pengin mencatat.',
  ),
  _written(
    'e3',
    4,
    'Menunda lagi',
    'Yang menguras: brief baru.\n\nAku scroll dulu sampai lupa waktu, lalu '
        'menyalahkan diri. Akhirnya filenya tetap kubuka.',
  ),
  _written(
    'e6',
    6,
    'Jalan belakang sekolah',
    'Tiba-tiba keinget jalan pulang lewat belakang sekolah.\n\n'
        'Dulu aku paling berani ngomong di kelas. Sekarang mau bilang tidak ke '
        'klien saja mikir seharian.',
  ),
  _written(
    'e4',
    8,
    'Jam satu lagi',
    'Balasan klien kubuka jam satu pagi.\n\nSetelah itu tetap scroll.',
  ),
  _written(
    'e5',
    9,
    'Rencana Senin',
    'Mau mulai dari satu tugas',
    status: 'draft',
  ),
  _written('e15', 10, 'Catatan pendek', 'Cuma mau bilang hari ini hujan lama.'),
  _written(
    'e7',
    11,
    'Lewat tengah malam',
    'Balas revisi sampai lewat tengah malam.',
  ),
  _written(
    'e8',
    13,
    'Teras rumah',
    'Ibu selalu nunggu di teras kalau aku telat.',
  ),
  _written('e9', 15, 'Revisi ketiga', 'Revisi ketiga untuk poster yang sama.'),
  _written(
    'e10',
    17,
    'Kepala penuh',
    'Revisi datang sore, tidurku mundur lagi.',
  ),
  _written('e11', 20, 'Es teh seribuan', 'Kantin sekolah dan es teh seribuan.'),
  _written('e12', 22, 'Rencana kecil', 'Mau coba jalan pagi sekali saja.'),
  _written('e13', 24, 'Minggu yang padat', 'Dua klien minta revisi bersamaan.'),
];

const _demoThemeNames = {
  't1': 'Revisi klien',
  't2': 'Susah tidur',
  't3': 'Masa SMA',
  't4': 'HP sebelum tidur',
  't5': 'Ibu',
};

const _demoThemeLinks = {
  'e1': ['t1', 't2'],
  'e2': ['t2'],
  'e3': ['t1', 't4'],
  'e6': ['t3', 't5'],
  'e4': ['t1', 't2', 't4'],
  'e7': ['t1', 't2', 't4'],
  'e8': ['t3', 't5'],
  'e9': ['t1'],
  'e10': ['t1', 't2'],
  'e11': ['t3'],
  'e13': ['t1'],
};

/// Themes held in memory. [journals] decides which entries still count.
class DemoThemeRepository implements ThemeRepository {
  DemoThemeRepository(this.journals, {bool empty = false})
    : _names = Map.of(_demoThemeNames),
      _links = {
        if (!empty)
          for (final link in _demoThemeLinks.entries) link.key: [...link.value],
      };

  final DemoJournalRepository journals;
  final Map<String, String> _names;
  final Map<String, List<String>> _links;

  Future<List<JournalEntry>> _published() async => [
    for (final entry in (await journals.list()).items)
      if (!entry.isDraft) entry,
  ];

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async {
    final entries = [
      for (final entry in await _published())
        if ((from == null || entry.entryDate.compareTo(_iso(from)) >= 0) &&
            (to == null || entry.entryDate.compareTo(_iso(to)) <= 0))
          entry,
    ];
    final themes = <ThemeSummary>[];
    for (final theme in _names.entries) {
      final marks = [
        for (final entry in entries)
          if (_links[entry.id]?.contains(theme.key) ?? false)
            ThemeMark(
              journalId: entry.id,
              date: DateTime.parse(entry.entryDate),
            ),
      ];
      if (marks.isEmpty) continue;
      themes.add(
        ThemeSummary(
          id: theme.key,
          name: theme.value,
          entryCount: marks.length,
          lastDate: marks.first.date,
          entries: marks,
        ),
      );
    }
    themes.sort((a, b) {
      final byCount = b.entryCount.compareTo(a.entryCount);
      return byCount != 0 ? byCount : b.lastDate.compareTo(a.lastDate);
    });
    return ThemeOverview(journalCount: entries.length, themes: themes);
  }

  @override
  Future<ThemeDetail> get(String id) async {
    final entries = [
      for (final entry in await _published())
        if (_links[entry.id]?.contains(id) ?? false)
          ThemeEntry(
            journalId: entry.id,
            date: DateTime.parse(entry.entryDate),
            title: entry.title,
            excerpt: entry.excerpt,
            themes: await forJournal(entry.id),
          ),
    ];
    return ThemeDetail(id: id, name: _names[id] ?? '', entries: entries);
  }

  @override
  Future<List<ThemeRef>> forJournal(String journalId) async => [
    for (final id in _links[journalId] ?? const <String>[])
      if (_names[id] != null) ThemeRef(id: id, name: _names[id]!),
  ];

  @override
  Future<void> add(String journalId, String name) async {
    final existing = _names.entries
        .where((theme) => theme.value.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    final id = existing?.key ?? 'u${_names.length + 1}';
    _names.putIfAbsent(id, () => name);
    final links = _links.putIfAbsent(journalId, () => []);
    if (!links.contains(id)) links.add(id);
  }

  @override
  Future<void> remove(String journalId, String themeId) async {
    _links[journalId]?.remove(themeId);
  }

  @override
  Future<void> rename(String id, String name) async => _names[id] = name;

  @override
  Future<void> merge(String id, String intoId) async {
    for (final links in _links.values) {
      if (links.remove(id) && !links.contains(intoId)) links.add(intoId);
    }
    _names.remove(id);
  }

  @override
  Future<void> delete(String id) async {
    _names.remove(id);
    for (final links in _links.values) {
      links.remove(id);
    }
  }
}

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
      birthDate: '2003-05-12',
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
    AboutYou? about,
  }) async => _me = Me(
    user: _me.user,
    profile: Profile(
      displayName: displayName,
      language: language,
      timezone: timezone,
      communicationStyle: communicationStyle,
      gender: about == null ? _me.profile.gender : about.gender,
      birthDate: about == null ? _me.profile.birthDate : about.birthDate,
      city: about == null ? _me.profile.city : about.city,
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
  /// [dayOne] starts with a single entry, as a new account would.
  DemoJournalRepository({bool dayOne = false})
    : _items = dayOne ? [demoEntries.first] : [...demoEntries];

  final List<JournalEntry> _items;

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

const _insightTitle = 'Revisi malam, tidur mundur';
const _insightSummary =
    'Saat revisi klien datang malam, kamu sering menulis bahwa tidurmu ikut '
    'mundur.';

class DemoInsightRepository implements InsightRepository {
  /// [empty] is a new account.
  DemoInsightRepository({this.empty = false});

  final bool empty;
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
    periodStart: _iso(_day(11)),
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
        'Tiga catatan menyebut revisi yang datang malam, lalu tidur yang '
        'tertunda.',
    interpretation:
        'Mungkin yang berat bukan revisinya, tetapi rasa harus langsung '
        'membalas.',
    hypothesis: 'Balasan yang menunggu pagi mungkin tidak mengubah hasilnya.',
    confidence: 0.6,
    confidenceLabel: 'moderate',
    reflectionQuestion: 'Apa yang terjadi kalau balasannya menunggu pagi?',
    suggestedDirection: 'accept',
    efforts: const [
      'Balas revisi yang masuk setelah jam 21.00 besok pagi saja.',
      'Taruh HP di luar kamar sebelum tidur malam ini.',
    ],
    lens: const InsightLens(
      text:
          'Bedtime procrastination: menunda tidur padahal tidak ada yang '
          'menghalangi. Penelitiannya masih banyak berupa korelasi, jadi ini '
          'satu kemungkinan, bukan penjelasan pasti tentang kamu.',
      references: [
        CompanionReference(
          title:
              'Bedtime procrastination: introducing a new area of '
              'procrastination',
          authors: 'Kroese et al.',
          year: 2014,
          url: 'https://doi.org/10.3389/fpsyg.2014.00611',
        ),
      ],
    ),
    periodStart: _iso(_day(11)),
    periodEnd: _iso(_now),
    generationType: 'on_demand',
    evidence: [
      for (final (id, day, note) in [
        ('e7', 11, 'Balas revisi sampai lewat tengah malam.'),
        ('e4', 8, 'Balasan klien kubuka jam satu pagi.'),
        ('e1', 0, 'Revisi klien yang datang malam-malam.'),
      ])
        InsightEvidence(
          id: 'ev-$id',
          sourceType: 'journal',
          sourceId: id,
          note: note,
          sourceDate: _day(day),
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
  }) async =>
      InsightPage(items: [if (!empty) _item], nextCursor: null, hasMore: false);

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
  /// [empty] is a new account.
  DemoCompanionRepository({this.empty = false});

  final bool empty;
  final _conversation = Conversation(
    id: 'c1',
    title: 'Soal masa SMA',
    preview: 'Kenapa belakangan aku sering keinget SMA?',
    createdAt: _ago(1),
    updatedAt: _ago(1),
  );
  late final _untitled = Conversation(
    id: 'c2',
    title: null,
    preview: 'Klien kirim revisi jam sepuluh lagi, aku jadi susah tidur.',
    createdAt: _ago(5),
    updatedAt: _ago(5),
  );
  late final List<CompanionMessage> _messages = [if (!empty) ..._sample];

  late final List<CompanionMessage> _sample = [
    CompanionMessage(
      id: 'm1',
      role: 'user',
      content: 'Kenapa belakangan aku sering keinget SMA?',
      createdAt: _ago(1),
    ),
    CompanionMessage(
      id: 'm2',
      role: 'assistant',
      content:
          'Dari tiga tulisanmu, ingatan itu muncul bersama cerita soal berani '
          'bicara. Ini tafsiran, jadi cek apakah terasa pas.',
      createdAt: _ago(1),
      sources: [
        CompanionSource(
          journalId: 'e6',
          date: _day(6),
          title: 'Jalan belakang sekolah',
          snippet: 'Dulu aku paling berani ngomong di kelas.',
        ),
      ],
      references: const [
        CompanionReference(
          title: 'Reminiscence bump',
          authors: 'Wikipedia',
          url: 'https://en.wikipedia.org/wiki/Reminiscence_bump',
        ),
      ],
    ),
  ];

  @override
  Future<ConversationPage> listConversations({
    int limit = 20,
    String? cursor,
  }) async =>
      ConversationPage([if (!empty) _conversation, if (!empty) _untitled]);
  @override
  Future<Conversation> createConversation({String? title}) async =>
      Conversation(
        id: 'c-new',
        title: title,
        createdAt: _ago(0),
        updatedAt: _ago(0),
      );
  @override
  Future<Conversation> nameConversation(String conversationId) async =>
      Conversation(
        id: conversationId,
        title: 'obrolan contoh baru',
        createdAt: _ago(0),
        updatedAt: _ago(0),
      );
  @override
  Future<Conversation> renameConversation({
    required String conversationId,
    required String title,
  }) async => _conversation;
  @override
  Future<void> deleteConversation(String conversationId) async {}
  @override
  Future<MessagePage> listMessages(
    String conversationId, {
    int limit = 50,
    String? before,
  }) async => MessagePage([..._messages]);

  @override
  Future<SendResult> sendMessage({
    required String conversationId,
    required String content,
    String? idempotencyKey,
    CancelToken? cancel,
    String? replaceFrom,
  }) async {
    final at = _messages.indexWhere((message) => message.id == replaceFrom);
    if (at >= 0) _messages.removeRange(at, _messages.length);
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
  Future<void> deleteMessage(String messageId) async {
    var at = _messages.indexWhere((message) => message.id == messageId);
    if (at < 0) return;
    while (at > 0 && !_messages[at].isUser) {
      at--;
    }
    var end = at + 1;
    while (end < _messages.length && !_messages[end].isUser) {
      end++;
    }
    _messages.removeRange(at, end);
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
  DemoAccountRepository({this.themesAllowed = true});

  final bool themesAllowed;

  late PrivacyPreferences _privacy = PrivacyPreferences(
    themeExtractionEnabled: themesAllowed,
    trackerContextEnabled: false,
    profileContextEnabled: false,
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
    bool? themeExtractionEnabled,
    bool? trackerContextEnabled,
    bool? profileContextEnabled,
  }) async => _privacy = PrivacyPreferences(
    themeExtractionEnabled:
        themeExtractionEnabled ?? _privacy.themeExtractionEnabled,
    trackerContextEnabled:
        trackerContextEnabled ?? _privacy.trackerContextEnabled,
    profileContextEnabled:
        profileContextEnabled ?? _privacy.profileContextEnabled,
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

/// A short life line, kept in memory.
class DemoTimelineRepository implements TimelineRepository {
  /// [empty] is a new account.
  DemoTimelineRepository({bool empty = false})
    : _items = [
        if (!empty) ...const [
          LifeMoment(
            id: 't1',
            year: 2026,
            title: 'Kerja pertama sebagai desainer',
            note: 'Masih belajar menghadapi revisi.',
            stage: 'Awal bekerja',
          ),
          LifeMoment(id: 't2', year: 2025, title: 'Lulus kuliah'),
          LifeMoment(
            id: 't3',
            year: 2021,
            title: 'Pindah ke Bandung',
            stage: 'Kuliah',
          ),
          LifeMoment(
            id: 't4',
            year: 2019,
            title: 'Mulai berani bicara di kelas',
            stage: 'Sekolah',
          ),
        ],
      ];

  final List<LifeMoment> _items;
  int _next = 5;

  @override
  Future<List<LifeMoment>> list() async =>
      [..._items]..sort((a, b) => b.year.compareTo(a.year));

  LifeMoment _moment(String id, MomentDraft draft) => LifeMoment(
    id: id,
    year: draft.year,
    title: draft.title,
    note: draft.note,
    stage: draft.stage,
  );

  @override
  Future<void> create(MomentDraft draft) async =>
      _items.add(_moment('t${_next++}', draft));

  @override
  Future<void> update(String id, MomentDraft draft) async {
    final index = _items.indexWhere((item) => item.id == id);
    _items[index] = _moment(id, draft);
  }

  @override
  Future<void> delete(String id) async =>
      _items.removeWhere((item) => item.id == id);

  bool _filled = false;
  var _sources = (journals: true, chats: true, habits: false);

  FillOverview _overview([int added = 0]) => FillOverview(
    journals: FillSource(on: _sources.journals, allowed: true),
    chats: FillSource(on: _sources.chats, allowed: true),
    habits: FillSource(on: _sources.habits, allowed: true),
    added: added,
  );

  @override
  Future<FillOverview?> sources() async => _overview();

  @override
  Future<FillOverview?> fill() async {
    // Once, as the server fills at most once a week.
    if (_filled || _items.isEmpty) return _overview();
    _filled = true;
    _items.add(
      const LifeMoment(
        id: 'a1',
        year: 2026,
        title: 'Mulai kerja lepas desain',
        source: 'journal',
        sourceId: 'e6',
      ),
    );
    return _overview(1);
  }

  @override
  Future<void> setSources({
    required bool journals,
    required bool chats,
    required bool habits,
  }) async => _sources = (journals: journals, chats: chats, habits: habits);
}

/// Three trackers with some history, kept in memory.
class DemoStepRepository implements StepRepository {
  /// [empty] is a new account.
  DemoStepRepository({bool empty = false}) {
    if (!empty) {
      _items.add(
        SavedStep(
          id: 's1',
          text: 'Berhenti membuka laptop setelah jam 21.00.',
          status: 'open',
          note: null,
          due: true,
          createdAt: _day(3),
        ),
      );
    }
  }

  final List<SavedStep> _items = [];
  int _next = 2;

  @override
  Future<List<SavedStep>> list() async => [..._items];

  @override
  Future<SavedStep> create(String text, {String? insightId}) async {
    final step = SavedStep(
      id: 's${_next++}',
      text: text,
      status: 'open',
      note: null,
      due: false,
      createdAt: _now,
    );
    _items.insert(0, step);
    return step;
  }

  @override
  Future<SavedStep> update(
    String id, {
    String? status,
    String? note,
    bool later = false,
  }) async {
    final index = _items.indexWhere((step) => step.id == id);
    final old = _items[index];
    return _items[index] = SavedStep(
      id: old.id,
      text: old.text,
      status: status ?? old.status,
      note: note ?? old.note,
      due: status == null && !later && old.due,
      createdAt: old.createdAt,
    );
  }

  @override
  Future<void> delete(String id) async =>
      _items.removeWhere((step) => step.id == id);
}

class DemoTrackerRepository implements TrackerRepository {
  DemoTrackerRepository() {
    final now = DateTime.now().toUtc();
    DateTime ago(int days, [int hours = 0]) =>
        now.subtract(Duration(days: days, hours: hours));

    _add(
      id: 'demo-smoking',
      kind: TrackerKind.smoking,
      goal: TrackerGoal.quit,
      started: ago(41),
      events: [
        (
          TrackerEventKind.slip,
          ago(12),
          'Ikut teman nongkrong, lalu menyesal.',
        ),
        (TrackerEventKind.urge, ago(5), null),
        (TrackerEventKind.urge, ago(2), 'Sehabis rapat yang panjang.'),
      ],
    );
    _add(
      id: 'demo-social',
      kind: TrackerKind.socialMedia,
      goal: TrackerGoal.reduce,
      started: ago(20),
      events: [
        (TrackerEventKind.urge, ago(3), null),
        (TrackerEventKind.urge, ago(1), 'Buka tanpa sadar sebelum tidur.'),
      ],
    );
    _add(
      id: 'demo-gaming',
      kind: TrackerKind.gaming,
      goal: TrackerGoal.reduce,
      started: ago(9),
      showDays: false,
      events: const [],
    );
  }

  final List<Tracker> _trackers = [];
  final Map<String, List<TrackerEvent>> _events = {};

  void _add({
    required String id,
    required TrackerKind kind,
    required TrackerGoal goal,
    required DateTime started,
    required List<(TrackerEventKind, DateTime, String?)> events,
    bool showDays = true,
  }) {
    _trackers.add(
      Tracker(
        id: id,
        kind: kind,
        name: null,
        goal: goal,
        showDays: showDays,
        startedAt: started,
        archivedAt: null,
        summary: const TrackerSummary(),
      ),
    );
    _events[id] = [
      for (var i = 0; i < events.length; i++)
        TrackerEvent(
          id: '$id-$i',
          trackerId: id,
          kind: events[i].$1,
          occurredAt: events[i].$2,
          note: events[i].$3,
        ),
    ];
    _refresh(id);
  }

  /// Rebuilds a tracker's figures from its events, as the server would.
  void _refresh(String id) {
    final index = _trackers.indexWhere((t) => t.id == id);
    final tracker = _trackers[index];
    final events = [..._events[id] ?? <TrackerEvent>[]]
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    final now = DateTime.now().toUtc();

    DateTime run = tracker.startedAt;
    var longest = 0;
    var slips = 0;
    var urges = 0;
    DateTime? lastSlip;
    for (final e in events) {
      if (e.kind.beginsRun) {
        longest = longest > wholeDays(run, e.occurredAt)
            ? longest
            : wholeDays(run, e.occurredAt);
        run = e.occurredAt;
      }
      if (e.kind == TrackerEventKind.slip) {
        slips++;
        lastSlip = e.occurredAt;
      }
      if (e.kind == TrackerEventKind.urge &&
          now.difference(e.occurredAt).inDays < 30) {
        urges++;
      }
    }
    final quit = tracker.goal == TrackerGoal.quit;
    _trackers[index] = Tracker(
      id: tracker.id,
      kind: tracker.kind,
      name: tracker.name,
      goal: tracker.goal,
      showDays: tracker.showDays,
      startedAt: tracker.startedAt,
      archivedAt: tracker.archivedAt,
      summary: TrackerSummary(
        currentRunStartedAt: quit ? run : null,
        longestRunDays: quit ? longest : null,
        totalDays: wholeDays(tracker.startedAt, now),
        slipCount: slips,
        slips60d: slips,
        urges30d: urges,
        lastSlipAt: lastSlip,
      ),
    );
  }

  @override
  Future<TrackerList> list({bool includeArchived = false}) async =>
      TrackerList(supported: true, trackers: [..._trackers]);

  @override
  Future<Tracker> get(String id) async =>
      _trackers.firstWhere((t) => t.id == id);

  @override
  Future<Tracker> create({
    required String id,
    required TrackerKind kind,
    required TrackerGoal goal,
    String? name,
    bool showDays = true,
    DateTime? startedAt,
  }) async {
    _add(
      id: id,
      kind: kind,
      goal: goal,
      started: (startedAt ?? DateTime.now()).toUtc(),
      showDays: showDays,
      events: const [],
    );
    return get(id);
  }

  @override
  Future<Tracker> update(
    String id, {
    String? name,
    TrackerGoal? goal,
    bool? showDays,
    bool? archived,
  }) async {
    final index = _trackers.indexWhere((t) => t.id == id);
    _trackers[index] = _trackers[index].copyWith(
      name: name,
      goal: goal,
      showDays: showDays,
    );
    _refresh(id);
    return _trackers[index];
  }

  @override
  Future<void> delete(String id) async {
    _trackers.removeWhere((t) => t.id == id);
    _events.remove(id);
  }

  @override
  Future<List<TrackerEvent>> events(String id, {int limit = 50}) async =>
      [...?_events[id]]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  @override
  Future<void> addEvent(
    String trackerId, {
    required String id,
    required TrackerEventKind kind,
    required DateTime occurredAt,
    String? note,
  }) async {
    final list = _events.putIfAbsent(trackerId, () => []);
    if (list.any((e) => e.id == id)) return;
    list.add(
      TrackerEvent(
        id: id,
        trackerId: trackerId,
        kind: kind,
        occurredAt: occurredAt,
        note: note,
      ),
    );
    _refresh(trackerId);
  }

  @override
  Future<void> deleteEvent(String trackerId, String eventId) async {
    _events[trackerId]?.removeWhere((e) => e.id == eventId);
    _refresh(trackerId);
  }
}
