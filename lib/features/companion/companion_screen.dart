import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/offline_notice.dart';
import '../../shared/widgets/soft_orb.dart';
import 'companion_markdown.dart';
import 'companion_models.dart';
import 'companion_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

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
        await ref.read(authControllerProvider.notifier).logout();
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
            'Semua pesan dalam percakapan ini akan dihapus dari akun Anda.',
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
        await ref.read(authControllerProvider.notifier).logout();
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
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          bottom: false,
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
                    if (_conversations.length > 1)
                      _buildConversationChips(theme),
                    Expanded(
                      child: _messages.isEmpty
                          ? _Welcome(onPrompt: _usePrompt)
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                              itemCount: _messages.length,
                              itemBuilder: (context, index) => _Bubble(
                                key: ValueKey(_messages[index].id),
                                message: _messages[index],
                              ),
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
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Companion', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Ruang untuk berpikir dengan suara.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SoftOrb(size: 44, colors: [AppColors.violet, AppColors.sky]),
          const SizedBox(width: 8),
          if (_selected != null)
            PopupMenuButton<String>(
              tooltip: 'Opsi percakapan',
              icon: const Icon(Icons.more_vert),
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
          IconButton(
            tooltip: 'Percakapan baru',
            onPressed: _loading ? null : _newConversation,
            icon: const Icon(AppIcons.addComment),
          ),
        ],
      ),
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
    final media = MediaQuery.of(context);
    final keyboardOpen = media.viewInsets.bottom > 0;
    final bottomPadding = keyboardOpen ? 10.0 : 76 + media.viewPadding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, bottomPadding),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(26),
          boxShadow: AppColors.cardShadow,
        ),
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
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            _SendButton(sending: _sending, onPressed: _send),
          ],
        ),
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
    return Opacity(
      opacity: sending ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: sending ? null : onPressed,
          child: Ink(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDeep],
              ),
            ),
            child: sending
                ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(AppIcons.arrowUp, color: Colors.white, size: 20),
          ),
        ),
      ),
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
        gradient: isUser
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFDCEBFF), Color(0xFFC9DBFF)],
              )
            : null,
        color: isUser ? null : AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(22),
          topRight: const Radius.circular(22),
          bottomLeft: Radius.circular(isUser ? 22 : 6),
          bottomRight: Radius.circular(isUser ? 6 : 22),
        ),
        boxShadow: isUser ? null : AppColors.cardShadow,
      ),
      child: isUser
          ? SelectableText(
              message.content,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
            )
          : CompanionMarkdownText(
              text: message.content,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
            ),
    );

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
          if (!isUser && message.sources.isNotEmpty)
            _SourcesCard(sources: message.sources),
          if (!isUser)
            _MessageFeedback(key: ValueKey(message.id), message: message),
        ],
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
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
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
        borderRadius: BorderRadius.circular(16),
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
            const SoftOrb(size: 108, colors: [AppColors.violet, AppColors.sky]),
            const SizedBox(height: 22),
            Text(
              'Mau mulai dari mana?',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Ceritakan apa yang sedang Anda pikirkan. Saya tidak menggantikan bantuan profesional.',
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
