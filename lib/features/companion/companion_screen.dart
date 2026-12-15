import 'dart:async';

import '../../shared/widgets/sela_mark.dart';
import '../../shared/widgets/page_header.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../privacy/consent.dart';
import '../../shared/widgets/offline_notice.dart';
import 'companion_controller.dart';
import '../journal/journal_list_controller.dart';
import '../themes/home_pattern.dart' show patternThreshold;
import 'companion_draft.dart';
import 'companion_markdown.dart';
import 'companion_models.dart';
import 'crisis_call.dart';
import 'reference_list.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../../shared/widgets/compact_toggle.dart';

import 'package:sela/app/theme/app_icons.dart';

class CompanionScreen extends ConsumerStatefulWidget {
  const CompanionScreen({super.key});

  @override
  ConsumerState<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends ConsumerState<CompanionScreen> {
  final _inputController = TextEditingController();
  final _composerFocus = FocusNode();
  final _scrollController = ScrollController();
  final _newReplyKey = GlobalKey();
  static const _firstPage = ValueKey('first-page');

  /// The message being rewritten in the composer.
  CompanionMessage? _editing;

  CompanionController get _controller => ref.read(companionProvider.notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(_takeDraft);
  }

  /// Fills the composer with what another screen suggested. Anything already
  /// typed is left alone.
  void _takeDraft() {
    if (!mounted) return;
    final draft = ref.read(companionDraftProvider);
    if (draft == null) return;
    ref.read(companionDraftProvider.notifier).clear();
    // What another screen suggests starts a chat of its own.
    final state = ref.read(companionProvider).value;
    if (state?.selected != null && !state!.sending) unawaited(_close());
    if (_inputController.text.trim().isEmpty) _inputController.text = draft;
  }

  @override
  void dispose() {
    _inputController.dispose();
    _composerFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _select(Conversation conversation) async {
    _stopEditing();
    await _controller.select(conversation);
    if (mounted) _scrollToBottom();
  }

  Future<void> _rename(Conversation conversation) async {
    final controller = TextEditingController(text: conversation.title ?? '');
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ubah nama percakapan'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 200,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Nama percakapan'),
            onSubmitted: (value) =>
                Navigator.of(dialogContext).pop(value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (title == null || title.isEmpty || !mounted) {
      return;
    }

    await _controller.rename(conversation, title);
  }

  Future<void> _delete(Conversation conversation) async {
    if (!await _confirm(
          'Hapus percakapan?',
          'Semua pesan dalam percakapan ini akan dihapus dari akunmu.',
          'Hapus',
        ) ||
        !mounted) {
      return;
    }
    if (ref.read(companionProvider).value?.selected?.id == conversation.id) {
      _stopEditing();
    }
    await _controller.delete(conversation);
  }

  Future<void> _close() async {
    _stopEditing();
    await _controller.close();
  }

  Future<void> _newConversation() async {
    _composerFocus.requestFocus();
    await _close();
  }

  void _stopEditing() {
    if (_editing == null) return;
    _inputController.clear();
    setState(() => _editing = null);
  }

  Future<void> _onMessageAction(
    _MessageAction action,
    CompanionMessage message,
  ) async {
    final messages = ref.read(companionProvider).value?.messages ?? const [];
    // The person's message this one belongs to: itself, or the one a reply
    // answers.
    var at = messages.indexWhere((item) => item.id == message.id);
    while (at > 0 && !messages[at].isUser) {
      at--;
    }
    if (at < 0 || !messages[at].isUser) return;
    final asked = messages[at];

    switch (action) {
      case _MessageAction.edit:
        setState(() => _editing = asked);
        _inputController.text = asked.content;
        _composerFocus.requestFocus();
      case _MessageAction.replay:
        var end = at + 1;
        while (end < messages.length && !messages[end].isUser) {
          end++;
        }
        final later = messages.length - end;
        if (later > 0 &&
            !await _confirm(
              'Ulang dari sini?',
              '$later pesan sesudah bagian ini akan dihapus, lalu SELA '
                  'menjawab lagi.',
              'Ulang',
            )) {
          return;
        }
        if (!mounted) return;
        _stopEditing();
        _scrollToBottom();
        final outcome = await _controller.send(
          asked.content,
          replaceFrom: asked.id,
        );
        if (!mounted) return;
        if (outcome == SendOutcome.sent) _scrollToNewReply();
        if (outcome == SendOutcome.needsConsent) await _askConsent();
      case _MessageAction.delete:
        if (!await _confirm(
          'Hapus pesan ini?',
          'Pesanmu dan balasan SELA untuknya dihapus permanen. Ingatan yang '
              'sudah kamu konfirmasi tetap ada untuk kamu tinjau.',
          'Hapus',
        )) {
          return;
        }
        if (!mounted) return;
        _stopEditing();
        await _controller.deleteMessage(message);
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// The server keeps AI closed until age and terms are agreed.
  Future<void> _askConsent() async {
    final saved = await askConsent(context, ref);
    if (saved != null && mounted) {
      _controller.consentSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tersimpan. Kirim pesannya lagi.')),
      );
    }
  }

  Future<void> _send() async {
    final content = _inputController.text.trim();
    if (content.isEmpty || !_controller.canSend) {
      return;
    }
    _inputController.clear();
    final editing = _editing;
    if (editing != null) setState(() => _editing = null);
    _scrollToBottom();
    final outcome = await _controller.send(content, replaceFrom: editing?.id);
    if (!mounted) {
      return;
    }
    // Nothing changed on the server, so the edit is still open.
    if (editing != null && outcome != SendOutcome.sent) {
      setState(() => _editing = editing);
    }
    switch (outcome) {
      case SendOutcome.sent:
        _scrollToNewReply();
      case SendOutcome.failed || SendOutcome.cancelled:
        _restorePending(content);
      case SendOutcome.needsConsent:
        _restorePending(content);
        // Ask now; the message is back in the composer, so one tap sends it.
        await _askConsent();
      case SendOutcome.ignored || SendOutcome.sessionEnded:
        break;
    }
  }

  /// Puts an unsent message back in the composer, above anything typed while it
  /// was on its way. The server keeps nothing of it, so this is the only copy.
  void _restorePending(String content) {
    final typed = _inputController.text.trim();
    _inputController.text = typed.isEmpty || typed == content
        ? content
        : '$content\n\n$typed';
  }

  /// A new reply is read from its first line. Landing at the bottom would hide
  /// the start of a long reply, and with it a crisis number or a source list.
  /// The scroll stops at the end of the list, so a short reply still shows whole.
  void _scrollToNewReply() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final reply = _newReplyKey.currentContext;
      if (reply == null) {
        _scrollToBottom();
        return;
      }
      unawaited(
        Scrollable.ensureVisible(
          reply,
          alignment: 0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  /// Lands on the last line. The list builds lazily, so its end is only an
  /// estimate until the items there exist: jump until it stops moving.
  void _scrollToBottom([int attempt = 0]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent || attempt >= 10) {
        return;
      }
      _scrollController.jumpTo(position.maxScrollExtent);
      _scrollToBottom(attempt + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ref.listen(companionDraftProvider, (_, next) {
      if (next != null) Future.microtask(_takeDraft);
    });
    final async = ref.watch(companionProvider);
    final state = async.value ?? const CompanionState();
    final messages = state.shown;
    final pending = state.pendingHere;
    final inChat = state.inChat;
    // Someone who has barely written is not asked about their writing.
    final newWriter =
        (ref.watch(journalListProvider).value?.items.length ??
            patternThreshold) <
        patternThreshold;
    final screen = Scaffold(
      body: SafeArea(
        // The bottom inset is the floating navigation bar.
        top: false,
        child: async.isLoading || state.loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  _buildHeader(theme, state),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: OfflineNotice(
                      feature: 'Companion',
                      message: 'Riwayat percakapan tersimpan tetap bisa dibaca. Mengirim pesan baru memerlukan koneksi.',
                    ),
                  ),
                  Expanded(
                    child: !inChat
                        ? _buildLanding(theme, state, newWriter)
                        : messages.isEmpty && pending == null
                        ? _EmptyChat(onPrompt: _usePrompt, newWriter: newWriter)
                        : _buildMessages(state),
                  ),
                  if (state.error != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        state.error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  if (_editing != null) _buildEditingBar(theme),
                  _buildComposer(theme, state),
                ],
              ),
      ),
    );
    // The phone's back button leaves a chat for the list.
    return PopScope(
      canPop: !inChat || state.selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: screen,
    );
  }

  Widget _buildMessages(CompanionState state) {
    final messages = state.shown;
    final pending = state.pendingHere;
    // Messages before this index were loaded later, by scrolling up.
    final split = messages.indexWhere(
      (message) => message.id == state.firstPageId,
    );
    final start = split < 0 ? 0 : split;

    Widget bubbleAt(int index) {
      final message = messages[index];
      final bubble = _Bubble(
        key: ValueKey(message.id),
        message: message,
        onAction: state.sending
            ? null
            : (action) => _onMessageAction(action, message),
      );
      return message.id == state.newReplyId
          ? KeyedSubtree(key: _newReplyKey, child: bubble)
          : bubble;
    }

    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (state.olderCursor != null &&
            metrics.axis == Axis.vertical &&
            metrics.pixels <= metrics.minScrollExtent + 200) {
          unawaited(_controller.loadOlder());
        }
        return false;
      },
      child: CustomScrollView(
        // A new one for each chat, so it starts from its own first page.
        key: ValueKey(state.selected?.id),
        controller: _scrollController,
        center: _firstPage,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            // Grows upwards: index 0 sits next to the first page.
            sliver: SliverList.builder(
              itemCount: start + (state.loadingOlder ? 1 : 0),
              itemBuilder: (context, index) => index < start
                  ? bubbleAt(start - 1 - index)
                  : const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
            ),
          ),
          SliverPadding(
            key: _firstPage,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            sliver: SliverList.builder(
              itemCount: messages.length - start + (pending == null ? 0 : 2),
              itemBuilder: (context, index) {
                final at = start + index;
                if (at < messages.length) return bubbleAt(at);
                if (at == messages.length) {
                  return _Bubble(key: ValueKey(pending!.id), message: pending);
                }
                return state.holding
                    ? _UndoSend(onUndo: _controller.stop)
                    : const _ThinkingBubble();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, CompanionState state) {
    final selected = state.selected;
    return PageHeader(
      title: 'Companion',
      actions: [
        if (selected != null) ...[
          SoftIconButton(
            icon: AppIcons.arrowBack,
            tooltip: 'Semua percakapan',
            onPressed: _close,
          ),
          const SizedBox(width: 4),
          _ChatMenu(
            tooltip: 'Opsi percakapan',
            style: SoftIconButton.style,
            onRename: () => _rename(selected),
            onDelete: () => _delete(selected),
          ),
          const SizedBox(width: 4),
          SoftIconButton(
            icon: AppIcons.plus,
            tooltip: 'Percakapan baru',
            onPressed: _newConversation,
          ),
        ],
      ],
    );
  }

  /// What the tab opens with: a greeting, ways to begin, and the chats so far.
  Widget _buildLanding(ThemeData theme, CompanionState state, bool newWriter) {
    final chats = state.conversations;
    if (chats.isEmpty) {
      return _EmptyChat(onPrompt: _usePrompt, newWriter: newWriter);
    }
    // Short, so the chats are in sight without scrolling.
    final greeting = _Greeting(
      onPrompt: _usePrompt,
      newWriter: newWriter,
      compact: true,
    );
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (metrics.axis == Axis.vertical &&
            metrics.pixels >= metrics.maxScrollExtent - 300) {
          unawaited(_controller.loadMoreConversations());
        }
        return false;
      },
      child: ListView.builder(
        key: const PageStorageKey('chats'),
        padding: const EdgeInsets.only(bottom: 12),
        itemCount: chats.length + 2 + (state.loadingConversations ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) return greeting;
          if (index == 1) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text('Obrolanmu', style: theme.textTheme.titleMedium),
            );
          }
          if (index - 2 == chats.length) {
            return const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final chat = chats[index - 2];
          return _ChatCard(
            key: ValueKey(chat.id),
            conversation: chat,
            onOpen: () => _select(chat),
            onRename: () => _rename(chat),
            onDelete: () => _delete(chat),
          );
        },
      ),
    );
  }

  Widget _buildEditingBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
      child: Row(
        children: [
          const Icon(AppIcons.pencil, size: 16, color: AppColors.primaryDeep),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mengubah pesan. Pesan sesudahnya akan diganti.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Batal mengubah',
            icon: const Icon(AppIcons.close, size: 18),
            onPressed: _stopEditing,
          ),
        ],
      ),
    );
  }

  Widget _buildComposer(ThemeData theme, CompanionState state) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.soft,
      ),
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _inputController,
              focusNode: _composerFocus,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              onChanged: _controller.typed,
              decoration: InputDecoration(
                hintText: state.inChat
                    ? 'Tulis pesan...'
                    : 'Tulis untuk obrolan baru...',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(width: 4),
          _SendButton(
            sending: state.sending,
            holding: state.holding,
            onSend: _send,
            onStop: _controller.stop,
          ),
        ],
      ),
    );
  }

  /// A suggestion only fills the composer: the person sends it, or changes it
  /// first.
  void _usePrompt(String prompt) {
    _inputController.text = prompt;
    _composerFocus.requestFocus();
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.sending,
    required this.holding,
    required this.onSend,
    required this.onStop,
  });

  final bool sending;
  final bool holding;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      tooltip: !sending
          ? 'Kirim pesan'
          : holding
          ? 'Batalkan kiriman'
          : 'Hentikan',
      onPressed: sending ? onStop : onSend,
      icon: Icon(
        sending ? AppIcons.stop : AppIcons.arrowUp,
        size: 20,
        fill: sending ? 1 : 0,
      ),
    );
  }
}

enum _MessageAction { edit, replay, delete }

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message, this.onAction});

  final CompanionMessage message;

  /// Null while a message is on its way, and on that message itself.
  final ValueChanged<_MessageAction>? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;
    final time = DateFormat(
      'HH.mm',
      'id_ID',
    ).format(message.createdAt.toLocal());

    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.fromLTRB(15, 12, 15, 11),
      decoration: BoxDecoration(
        color: isUser ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(isUser ? 20 : 6),
          bottomRight: Radius.circular(isUser ? 6 : 20),
        ),
      ),
      child: isUser
          ? SelectableText(
              message.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.55,
                color: Colors.white,
              ),
            )
          : CompanionMarkdownText(
              text: message.content,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
            ),
    );

    final callable = isUser ? const <String>[] : crisisNumbers(message.content);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  isUser ? time : 'SELA · $time',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: AppColors.muted,
                    letterSpacing: isUser ? 0 : 0.6,
                  ),
                ),
              ),
              if (onAction != null)
                PopupMenuButton<_MessageAction>(
                  tooltip: 'Opsi pesan',
                  onSelected: onAction,
                  itemBuilder: (context) => [
                    if (isUser)
                      const PopupMenuItem(
                        value: _MessageAction.edit,
                        child: Text('Ubah'),
                      ),
                    const PopupMenuItem(
                      value: _MessageAction.replay,
                      child: Text('Ulang dari sini'),
                    ),
                    const PopupMenuItem(
                      value: _MessageAction.delete,
                      child: Text('Hapus'),
                    ),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Icon(
                      AppIcons.more,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ),
                )
              else
                const SizedBox(height: 30),
            ],
          ),
          bubble,
          if (callable.isNotEmpty) CrisisCallButtons(numbers: callable),
          if (!isUser)
            _ReplyExtras(key: ValueKey(message.id), message: message),
        ],
      ),
    );
  }
}

/// Sources and feedback under a reply, closed until asked for.
class _ReplyExtras extends StatefulWidget {
  const _ReplyExtras({super.key, required this.message});

  final CompanionMessage message;

  @override
  State<_ReplyExtras> createState() => _ReplyExtrasState();
}

class _ReplyExtrasState extends State<_ReplyExtras> {
  bool _sources = false;
  bool _references = false;
  bool _feedback = false;

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 4,
          children: [
            if (message.hasSources)
              CompactToggle(
                label: 'Sumber (${message.sources.length})',
                open: _sources,
                onTap: () => setState(() => _sources = !_sources),
              ),
            if (message.hasReferences)
              CompactToggle(
                label: 'Bacaan (${message.references.length})',
                open: _references,
                onTap: () => setState(() => _references = !_references),
              ),
            CompactToggle(
              label: 'Masukan',
              open: _feedback,
              onTap: () => setState(() => _feedback = !_feedback),
            ),
          ],
        ),
        if (_sources) _SourcesCard(sources: message.sources),
        if (_references) ReferenceList(references: message.references),
        // Kept while closed, so what was ticked or sent is not forgotten.
        Visibility(
          visible: _feedback,
          maintainState: true,
          child: _MessageFeedback(message: message),
        ),
      ],
    );
  }
}

/// Under a message that has not left the phone yet.
class _UndoSend extends StatelessWidget {
  const _UndoSend({required this.onUndo});

  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            'Segera dikirim',
            style: theme.textTheme.labelSmall?.copyWith(color: AppColors.muted),
          ),
          TextButton(onPressed: onUndo, child: const Text('Batalkan')),
        ],
      ),
    );
  }
}

/// Placeholder where the answer will land while SELA is still replying.
class _ThinkingBubble extends StatefulWidget {
  const _ThinkingBubble();

  @override
  State<_ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<_ThinkingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      label: 'SELA sedang menyiapkan jawaban',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 5, left: 4),
              child: Text(
                'SELA · menyiapkan jawaban',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: AppColors.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                    bottomLeft: Radius.circular(6),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (var i = 0; i < 3; i++) _dot(i)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(int i) {
    final phase = (_controller.value - i * 0.18) % 1.0;
    final lift = phase < 0.5 ? Curves.easeInOut.transform(phase * 2) : 0.0;
    final wave = lift < 0.5 ? lift * 2 : (1 - lift) * 2;
    return Padding(
      padding: EdgeInsets.only(right: i == 2 ? 0 : 6),
      child: Transform.translate(
        offset: Offset(0, -4 * wave),
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(AppColors.sky, AppColors.primary, wave),
          ),
        ),
      ),
    );
  }
}

class _SourcesCard extends StatelessWidget {
  const _SourcesCard({required this.sources});

  final List<CompanionSource> sources;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 300),
      margin: const EdgeInsets.only(top: 2, bottom: 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outlineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sumber jurnal',
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.muted,
              letterSpacing: 0.4,
            ),
          ),
          for (final source in sources)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.primaryDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (source.date != null)
                    Text(
                      DateFormat('d MMM yyyy', 'id_ID').format(source.date!),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  if (source.snippet.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        source.snippet,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MessageFeedback extends ConsumerStatefulWidget {
  const _MessageFeedback({required this.message});

  final CompanionMessage message;

  @override
  ConsumerState<_MessageFeedback> createState() => _MessageFeedbackState();
}

class _MessageFeedbackState extends ConsumerState<_MessageFeedback> {
  bool? _helpful;
  bool? _sourceCorrect;
  bool _sending = false;
  bool _submitted = false;
  String? _error;

  Future<void> _submit() async {
    final helpful = _helpful;
    if (helpful == null || _sending) {
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(submitCompanionFeedbackProvider)(
        messageId: widget.message.id,
        helpful: helpful,
        sourceCorrect: widget.message.hasSources ? _sourceCorrect : null,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        _submitted = true;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = error.userMessage;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = 'Masukan belum terkirim.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_submitted) {
      return Padding(
        padding: const EdgeInsets.only(top: 8, left: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.check, size: 15, color: AppColors.success),
            const SizedBox(width: 5),
            Text(
              'Terima kasih atas masukannya.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 300),
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outlineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Membantu?',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              ChoiceChip(
                label: const Text('Ya'),
                selected: _helpful == true,
                onSelected: _sending
                    ? null
                    : (_) => setState(() => _helpful = true),
                visualDensity: VisualDensity.compact,
              ),
              ChoiceChip(
                label: const Text('Tidak'),
                selected: _helpful == false,
                onSelected: _sending
                    ? null
                    : (_) => setState(() => _helpful = false),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (widget.message.hasSources)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Sumber tepat?',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Ya'),
                    selected: _sourceCorrect == true,
                    onSelected: _sending
                        ? null
                        : (_) => setState(() => _sourceCorrect = true),
                    visualDensity: VisualDensity.compact,
                  ),
                  ChoiceChip(
                    label: const Text('Tidak'),
                    selected: _sourceCorrect == false,
                    onSelected: _sending
                        ? null
                        : (_) => setState(() => _sourceCorrect = false),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _error!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _helpful == null || _sending ? null : _submit,
              child: _sending
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Kirim'),
            ),
          ),
        ],
      ),
    );
  }
}

/// A chat with nothing in it yet.
class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.onPrompt, required this.newWriter});

  final ValueChanged<String> onPrompt;
  final bool newWriter;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: _Greeting(onPrompt: onPrompt, newWriter: newWriter),
    ),
  );
}

class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.onPrompt,
    required this.newWriter,
    this.compact = false,
  });

  final bool compact;

  final ValueChanged<String> onPrompt;
  final bool newWriter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prompts = newWriter
        ? const [
            'Ada yang mengganjal hari ini.',
            'Aku butuh saran soal satu hal.',
            'Aku cuma mau cerita.',
          ]
        : const [
            'Apa yang sering muncul di tulisanku?',
            'Temani aku merapikan pikiran.',
            'Aku ingin menenangkan diri sebentar.',
          ];
    return Padding(
      padding: EdgeInsets.fromLTRB(28, compact ? 0 : 16, 28, compact ? 8 : 20),
      child: Column(
        children: [
          SelaMark(size: compact ? 36 : 72),
          SizedBox(height: compact ? 8 : 22),
          Text(
            'Mau mulai dari mana?',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            newWriter
                ? 'Satu cerita sudah cukup, tidak perlu menulis jurnal dulu. Aku tidak menggantikan bantuan profesional.'
                : 'Ceritakan apa yang sedang kamu pikirkan. Aku tidak menggantikan bantuan profesional.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.muted,
              height: 1.55,
            ),
          ),
          SizedBox(height: compact ? 8 : 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final prompt in prompts.take(compact ? 2 : 3))
                ActionChip(
                  label: Text(prompt),
                  onPressed: () => onPrompt(prompt),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatMenu extends StatelessWidget {
  const _ChatMenu({
    required this.tooltip,
    required this.onRename,
    required this.onDelete,
    this.style,
  });

  final String tooltip;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: tooltip,
    style: style,
    icon: const Icon(AppIcons.more),
    onSelected: (value) => value == 'rename' ? onRename() : onDelete(),
    itemBuilder: (context) => const [
      PopupMenuItem(value: 'rename', child: Text('Ubah nama')),
      PopupMenuItem(value: 'delete', child: Text('Hapus percakapan')),
    ],
  );
}

class _ChatCard extends StatelessWidget {
  const _ChatCard({
    super.key,
    required this.conversation,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
  });

  final Conversation conversation;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  String _when() {
    final at = conversation.updatedAt.toLocal();
    final now = DateTime.now();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(at.year, at.month, at.day)).inDays;
    if (days <= 0) return DateFormat('HH.mm').format(at);
    if (days == 1) return 'Kemarin';
    return DateFormat(
      at.year == now.year ? 'd MMM' : 'd MMM yyyy',
      'id_ID',
    ).format(at);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = conversation.title?.trim() ?? '';
    final preview = (conversation.preview ?? '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    // A chat nobody named is known by how it began.
    final heading = title.isNotEmpty
        ? title
        : preview.isNotEmpty
        ? preview
        : 'Percakapan';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 4, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        heading,
                        maxLines: title.isEmpty ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _when(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    _ChatMenu(
                      tooltip: 'Opsi $heading',
                      onRename: onRename,
                      onDelete: onDelete,
                    ),
                  ],
                ),
                if (title.isNotEmpty && preview.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
