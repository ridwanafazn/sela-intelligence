import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/companion/companion_controller.dart';
import 'package:sela/features/companion/companion_models.dart';
import 'package:sela/features/companion/companion_repository.dart';
import 'package:sela/features/journal/journal_analysis_controller.dart';
import 'package:sela/features/journal/journal_analysis_models.dart';
import 'package:sela/features/journal/journal_analysis_repository.dart';
import 'package:sela/features/journal/journal_editor_controller.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

/// Two people sign in on one phone, one after the other. Everything a screen
/// read for the first must be gone when the second opens the same screen.

final _now = DateTime.utc(2026, 12, 9);

JournalEntry _entry() => JournalEntry(
  id: 'j1',
  title: 'T',
  content: 'Isi',
  entryDate: '2026-12-09',
  status: 'active',
  version: 1,
  createdAt: _now,
  updatedAt: _now,
  remoteId: 'r1',
);

class _Companion implements CompanionRepository {
  @override
  Future<Conversation> nameConversation(String conversationId) async =>
      Conversation(
        id: conversationId,
        title: null,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  String owner = 'A';

  @override
  Future<ConversationPage> listConversations({
    int limit = 20,
    String? cursor,
  }) async => ConversationPage([
    Conversation(
      id: 'c-$owner',
      title: 'Punya $owner',
      createdAt: _now,
      updatedAt: _now,
    ),
  ]);

  @override
  Future<MessagePage> listMessages(
    String conversationId, {
    int limit = 50,
    String? before,
  }) async => MessagePage([
    CompanionMessage(
      id: 'm-$owner',
      role: 'user',
      content: 'Rahasia $owner',
      createdAt: _now,
    ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Analyses implements JournalAnalysisRepository {
  String owner = 'A';

  @override
  Future<JournalAnalysis?> get(String journalId) async =>
      JournalAnalysis.fromJson({
        'id': 'a-$owner',
        'journal_id': journalId,
        'summary': 'Ringkasan $owner',
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Themes implements ThemeRepository {
  String owner = 'A';

  @override
  Future<List<ThemeRef>> forJournal(String journalId) async => [
    ThemeRef(id: 't-$owner', name: 'Topik $owner'),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  test('the next person sees none of the last person’s screens', () async {
    final companion = _Companion();
    final analyses = _Analyses();
    final themes = _Themes();
    final container = ProviderContainer(
      overrides: [
        companionRepositoryProvider.overrideWithValue(companion),
        journalAnalysisRepositoryProvider.overrideWithValue(analyses),
        themeRepositoryProvider.overrideWithValue(themes),
      ],
    );
    addTearDown(container.dispose);

    // Person A opens the screens.
    final subs = [
      container.listen(companionProvider, (_, _) {}),
      container.listen(journalAnalysisProvider('j1'), (_, _) {}),
      container.listen(journalEditorProvider, (_, _) {}),
    ];
    var a = await container.read(companionProvider.future);
    await container
        .read(companionProvider.notifier)
        .select(a.conversations.single);
    a = container.read(companionProvider).requireValue;
    final analysisA = await container.read(
      journalAnalysisProvider('j1').future,
    );
    await container.read(journalEditorProvider.notifier).loadTopics(_entry());
    expect(a.messages.single.content, 'Rahasia A');
    expect(analysisA.analysis?.summary, 'Ringkasan A');
    expect(container.read(journalEditorProvider).single.name, 'Topik A');

    // They sign out: their screens go away.
    for (final sub in subs) {
      sub.close();
    }
    await Future<void>.delayed(Duration.zero);

    // Person B signs in and opens the same screens.
    companion.owner = 'B';
    analyses.owner = 'B';
    themes.owner = 'B';
    container.listen(companionProvider, (_, _) {});
    container.listen(journalAnalysisProvider('j1'), (_, _) {});
    container.listen(journalEditorProvider, (_, _) {});

    expect(container.read(journalEditorProvider), isEmpty);
    var b = await container.read(companionProvider.future);
    expect(b.messages, isEmpty);
    await container
        .read(companionProvider.notifier)
        .select(b.conversations.single);
    b = container.read(companionProvider).requireValue;
    final analysisB = await container.read(
      journalAnalysisProvider('j1').future,
    );
    expect(b.messages.single.content, 'Rahasia B');
    expect(b.conversations.single.title, 'Punya B');
    expect(analysisB.analysis?.summary, 'Ringkasan B');
  });
}
