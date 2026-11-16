import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'companion_models.dart';
import 'companion_repository.dart';

class CompanionScreen extends ConsumerStatefulWidget {
  const CompanionScreen({super.key});

  @override
  ConsumerState<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends ConsumerState<CompanionScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final Uuid _uuid = const Uuid();
  final List<Conversation> _conversations = [];
  final List<CompanionMessage> _messages = [];
  Conversation? _selected;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  String? _pendingKey;
  String? _pendingContent;

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrap);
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
        await ref.read(authControllerProvider.notifier).logout();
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
    });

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
        _inputController.clear();
        _pendingKey = null;
        _pendingContent = null;
      });
      _scrollToBottom();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).logout();
        return;
      }
      setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Pesan gagal dikirim.');
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Companion'),
        actions: [
          IconButton(
            tooltip: 'Percakapan baru',
            onPressed: _loading ? null : _newConversation,
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_conversations.length > 1)
                  SizedBox(
                    height: 48,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _conversations.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final conversation = _conversations[index];
                        return ChoiceChip(
                          label: Text(
                            conversation.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          selected: _selected?.id == conversation.id,
                          onSelected: (_) => _select(conversation),
                        );
                      },
                    ),
                  ),
                Expanded(
                  child: _messages.isEmpty
                      ? _Welcome(onPrompt: _usePrompt)
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) =>
                              _MessageBubble(message: _messages[index]),
                        ),
                ),
                if (_error != null)
                  Container(
                    width: double.infinity,
                    color: theme.colorScheme.errorContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                        fontSize: 13,
                      ),
                    ),
                  ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
                                  _inputController.text.trim() !=
                                      _pendingContent) {
                                _pendingKey = null;
                                _pendingContent = null;
                              }
                            },
                            decoration: const InputDecoration(
                              hintText: 'Tulis pesan...',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _sending ? null : _send,
                          icon: _sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.arrow_upward),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  void _usePrompt(String prompt) {
    _inputController.text = prompt;
    _send();
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final CompanionMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;
    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: 560),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isUser ? theme.colorScheme.primaryContainer : AppColors.surface,
        border: isUser
            ? null
            : Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(isUser ? 16 : 4),
          bottomRight: Radius.circular(isUser ? 4 : 16),
        ),
      ),
      child: SelectableText(
        message.content,
        style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
      ),
    );

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: isUser
            ? bubble
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SELA',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  bubble,
                ],
              ),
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
      'Apa yang paling terasa hari ini?',
      'Temani saya merapikan pikiran.',
      'Saya ingin menenangkan diri sebentar.',
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.spa_outlined,
              size: 46,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              'Saya di sini untuk menemani',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ceritakan apa yang sedang Anda pikirkan. Saya tidak menggantikan bantuan profesional.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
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
