import 'dart:async';

import '../../shared/widgets/sela_mark.dart';
import '../../shared/widgets/page_header.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../privacy/consent.dart';
import '../../core/providers.dart';
import '../../shared/widgets/offline_notice.dart';
import 'companion_draft.dart';
import 'companion_markdown.dart';
import 'companion_models.dart';
import 'companion_repository.dart';
import 'crisis_call.dart';
import '../../shared/widgets/soft_icon_button.dart';

import 'package:sela/app/theme/app_icons.dart';

class CompanionScreen extends ConsumerStatefulWidget {
  const CompanionScreen({super.key});

  @override
  ConsumerState<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends ConsumerState<CompanionScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _newReplyKey = GlobalKey();
  String? _newReplyId;
  final Uuid _uuid = const Uuid();
  final List<Conversation> _conversations = [];
  final List<CompanionMessage> _messages = [];
  Conversation? _selected;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  String? _pendingKey;
  String? _pendingContent;

  /// The user's message while its answer is on the way. Shown right away so
  /// the question never seems to vanish during the wait.
  CompanionMessage? _pendingMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrap);
    Future.microtask(_takeDraft);
  }

  /// Fills the composer with what another screen suggested. Anything already
  /// typed is left alone.
  void _takeDraft() {
    if (!mounted) return;
    final draft = ref.read(companionDraftProvider);
    if (draft == null) return;
    ref.read(companionDraftProvider.notifier).clear();
    if (_inputController.text.trim().isEmpty) _inputController.text = draft;
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = ref.read(companionRepositoryProvider);
      final conversations = await repository.listConversations();
      if (conversations.isEmpty) {
        final created = await repository.createConversation();
        _conversations.add(created);
        _selected = created;
      } else {
        _conversations
          ..clear()
          ..addAll(conversations);
        _selected = conversations.first;
      }
      if (_selected != null) {
        final messages = await repository.listMessages(_selected!.id);
        _messages
          ..clear()
          ..addAll(messages);
      }
      if (mounted) {
        setState(() {});
        _scrollToBottom();
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa memuat percakapan.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _select(Conversation conversation) async {
    if (_selected?.id == conversation.id || _loading) {
      return;
    }
    setState(() {
      _selected = conversation;
      _loading = true;
      _error = null;
    });
    try {
      final messages = await ref
          .read(companionRepositoryProvider)
          .listMessages(conversation.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _messages
          ..clear()
          ..addAll(messages);
      });
      _scrollToBottom();
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _newConversation() async {
    try {
      final created = await ref
          .read(companionRepositoryProvider)
          .createConversation();
      if (!mounted) {
        return;
      }
      setState(() {
        _conversations.insert(0, created);
        _selected = created;
        _messages.clear();
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.userMessage);
      }
    }
  }

  Future<void> _renameSelected() async {
    final conversation = _selected;
    if (conversation == null) {
      return;
    }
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

    try {
      final updated = await ref
          .read(companionRepositoryProvider)
          .renameConversation(conversationId: conversation.id, title: title);
      final conversations = await ref
          .read(companionRepositoryProvider)
          .listConversations();
      if (!mounted) {
        return;
      }
      setState(() {
        _conversations
          ..clear()
          ..addAll(conversations);
        _selected = _conversations.firstWhere(
          (item) => item.id == updated.id,
          orElse: () => updated,
        );
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      setState(() => _error = error.userMessage);
    }
  }

  Future<void> _deleteSelected() async {
    final conversation = _selected;
    if (conversation == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus percakapan?'),
          content: const Text(
            'Semua pesan dalam percakapan ini akan dihapus dari akunmu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await ref
          .read(companionRepositoryProvider)
          .deleteConversation(conversation.id);
      if (!mounted) {
        return;
      }
      final removedIndex = _conversations.indexWhere(
        (item) => item.id == conversation.id,
      );
      setState(() {
        _conversations.removeWhere((item) => item.id == conversation.id);
        _messages.clear();
        _selected = null;
      });
      if (_conversations.isEmpty) {
        await _newConversation();
      } else {
        final nextIndex = removedIndex < 0
            ? 0
            : (removedIndex >= _conversations.length
                  ? _conversations.length - 1
                  : removedIndex);
        await _select(_conversations[nextIndex]);
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      setState(() => _error = error.userMessage);
    }
  }

  Future<void> _send() async {
    final conversation = _selected;
    final content = _inputController.text.trim();
    if (conversation == null || content.isEmpty || _sending) {
      return;
    }

    final key = _pendingContent == content
        ? (_pendingKey ??= _uuid.v4())
        : (_pendingKey = _uuid.v4());
    _pendingContent = content;

    setState(() {
      _sending = true;
      _error = null;
      _pendingMessage = CompanionMessage(
        id: 'pending-$key',
        role: 'user',
        content: content,
        createdAt: DateTime.now(),
      );
      _inputController.clear();
    });
    _scrollToBottom();

    try {
      final result = await ref
          .read(companionRepositoryProvider)
          .sendMessage(
            conversationId: conversation.id,
            content: content,
            idempotencyKey: key,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _messages
          ..add(result.userMessage)
          ..add(result.assistantMessage);
        _pendingMessage = null;
        _pendingKey = null;
        _pendingContent = null;
        _newReplyId = result.assistantMessage.id;
      });
      _scrollToNewReply();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      setState(() {
        _restorePending(content);
        _error = error.userMessage;
      });
      if (error.isConsentRequired) {
        // The server keeps AI closed until age and terms are agreed. Ask now;
        // the message is back in the composer, so one tap sends it.
        final saved = await askConsent(context, ref);
        if (saved != null && mounted) {
          setState(() => _error = null);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tersimpan. Kirim pesannya lagi.')),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _restorePending(content);
          _error = 'Pesan gagal dikirim.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  /// Puts an unsent message back in the composer so the user can retry it
  /// with the same idempotency key.
  void _restorePending(String content) {
    _pendingMessage = null;
    if (_inputController.text.trim().isEmpty) {
      _inputController.text = content;
    }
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

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    ref.listen(companionDraftProvider, (_, next) {
      if (next != null) Future.microtask(_takeDraft);
    });
    return Scaffold(
      body: SafeArea(
        // The bottom inset is the floating navigation bar.
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  _buildHeader(theme),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: OfflineNotice(
                      feature: 'Companion',
                      message: 'Riwayat percakapan tersimpan tetap bisa dibaca. Mengirim pesan baru memerlukan koneksi.',
                    ),
                  ),
                  if (_conversations.length > 1) _buildConversationChips(theme),
                  Expanded(
                    child: _messages.isEmpty && _pendingMessage == null
                        ? _Welcome(onPrompt: _usePrompt)
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                            itemCount:
                                _messages.length +
                                (_pendingMessage == null ? 0 : 2),
                            itemBuilder: (context, index) {
                              if (index < _messages.length) {
                                final message = _messages[index];
                                final bubble = _Bubble(
                                  key: ValueKey(message.id),
                                  message: message,
                                );
                                return message.id == _newReplyId
                                    ? KeyedSubtree(
                                        key: _newReplyKey,
                                        child: bubble,
                                      )
                                    : bubble;
                              }
                              if (index == _messages.length) {
                                return _Bubble(
                                  key: ValueKey(_pendingMessage!.id),
                                  message: _pendingMessage!,
                                );
                              }
                              return const _ThinkingBubble();
                            },
                          ),
                  ),
                  if (_error != null)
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
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  _buildComposer(theme),
                ],
              ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return PageHeader(
      title: 'Companion',
      actions: [
        if (_selected != null)
          PopupMenuButton<String>(
            tooltip: 'Opsi percakapan',
            style: SoftIconButton.style,
            icon: const Icon(AppIcons.more),
            onSelected: (value) {
              if (value == 'rename') {
                _renameSelected();
              } else if (value == 'delete') {
                _deleteSelected();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'rename', child: Text('Ubah nama')),
              PopupMenuItem(value: 'delete', child: Text('Hapus percakapan')),
            ],
          ),
        const SizedBox(width: 4),
        SoftIconButton(
          icon: AppIcons.plus,
          tooltip: 'Percakapan baru',
          onPressed: _loading ? null : _newConversation,
        ),
      ],
    );
  }

  Widget _buildConversationChips(ThemeData theme) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _conversations.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final conversation = _conversations[index];
          final selected = _selected?.id == conversation.id;
          return ChoiceChip(
            label: Text(
              conversation.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            selected: selected,
            onSelected: (_) => _select(conversation),
          );
        },
      ),
    );
  }

  Widget _buildComposer(ThemeData theme) {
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
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              onChanged: (_) {
                if (_pendingContent != null &&
                    _inputController.text.trim() != _pendingContent) {
                  _pendingKey = null;
                  _pendingContent = null;
                }
              },
              decoration: const InputDecoration(
                hintText: 'Tulis pesan...',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(width: 4),
          _SendButton(sending: _sending, onPressed: _send),
        ],
      ),
    );
  }

  void _usePrompt(String prompt) {
    _inputController.text = prompt;
    _send();
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.sending, required this.onPressed});

  final bool sending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      tooltip: 'Kirim pesan',
      onPressed: sending ? null : onPressed,
      icon: sending
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(AppIcons.arrowUp, size: 20),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message});

  final CompanionMessage message;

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
          Padding(
            padding: const EdgeInsets.only(bottom: 5, left: 4, right: 4),
            child: Text(
              isUser ? time : 'SELA · $time',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: AppColors.muted,
                letterSpacing: isUser ? 0 : 0.6,
              ),
            ),
          ),
          bubble,
          if (callable.isNotEmpty) CrisisCallButtons(numbers: callable),
          if (!isUser && message.sources.isNotEmpty)
            _SourcesCard(sources: message.sources),
          if (!isUser)
            _MessageFeedback(key: ValueKey(message.id), message: message),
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
      margin: const EdgeInsets.only(top: 8),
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
  const _MessageFeedback({super.key, required this.message});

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
      await ref
          .read(companionRepositoryProvider)
          .submitFeedback(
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
      margin: const EdgeInsets.only(top: 7),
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

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onPrompt});

  final ValueChanged<String> onPrompt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const prompts = [
      'Apa yang sering muncul di tulisanku?',
      'Temani aku merapikan pikiran.',
      'Aku ingin menenangkan diri sebentar.',
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SelaMark(size: 72),
            const SizedBox(height: 22),
            Text(
              'Mau mulai dari mana?',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Ceritakan apa yang sedang kamu pikirkan. Aku tidak menggantikan bantuan profesional.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final prompt in prompts)
                  ActionChip(
                    label: Text(prompt),
                    onPressed: () => onPrompt(prompt),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
