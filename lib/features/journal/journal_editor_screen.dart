import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/soft_icon_button.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import '../themes/theme_widgets.dart';
import 'journal_models.dart';
import 'journal_revision.dart';
import 'journal_templates.dart';
import 'offline_journal_repository.dart';

import 'package:sela/app/theme/app_icons.dart';

enum _SaveState { idle, saving, saved, failed }

class JournalEditorScreen extends ConsumerStatefulWidget {
  const JournalEditorScreen({
    super.key,
    this.entry,
    this.entryId,
    this.templateId,
  });

  final JournalEntry? entry;
  final String? entryId;

  /// Opening line for a new page; ignored when an entry is being edited.
  final String? templateId;

  @override
  ConsumerState<JournalEditorScreen> createState() =>
      _JournalEditorScreenState();
}

class _JournalEditorScreenState extends ConsumerState<JournalEditorScreen> {
  final _titleController = TextEditingController();
  final _contentController = _TemplateTextController();
  final _contentFocus = FocusNode();
  final Uuid _uuid = const Uuid();

  JournalEntry? _entry;
  _SaveState _saveState = _SaveState.idle;
  String? _error;
  String? _idempotencyKey;
  DateTime? _lastSavedAt;
  Timer? _debounce;
  bool _loading = false;
  bool _saving = false;
  bool _dirty = false;
  bool _conflict = false;
  bool _pendingSave = false;
  bool _pendingPop = false;
  bool _allowPop = false;
  String? _pendingStatus;
  List<ThemeRef> _topics = const [];

  /// True once something was written, so other screens read it again.
  bool _changed = false;
  late final JournalRevision _revision;

  @override
  void initState() {
    super.initState();
    _revision = ref.read(journalRevisionProvider.notifier);
    final entry = widget.entry;
    if (entry != null) {
      _applyEntry(entry);
      Future.microtask(_loadTopics);
    } else if ((widget.entryId ?? '').isNotEmpty) {
      _loading = true;
      Future.microtask(_loadEntry);
    } else {
      final template = JournalTemplate.byId(widget.templateId);
      if (template != null) {
        final line = '${template.prefix} ';
        _contentController.value = TextEditingValue(
          text: line,
          selection: TextSelection.collapsed(offset: line.length),
        );
      }
    }
  }

  @override
  void dispose() {
    // After this frame: providers cannot change while the tree is unmounting.
    if (_changed) Future.microtask(_revision.bump);
    _debounce?.cancel();
    _titleController.dispose();
    _contentController.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _applyEntry(JournalEntry entry) {
    _entry = entry;
    _titleController.text = entry.title ?? '';
    _contentController.text = entry.content;
    _dirty = false;
    _conflict = false;
    _error = null;
    _saveState = _SaveState.saved;
    _lastSavedAt = entry.updatedAt.toLocal();
  }

  Future<void> _loadEntry() async {
    final id = widget.entryId;
    if (id == null || id.isEmpty) {
      return;
    }
    try {
      final entry = await ref.read(journalRepositoryProvider).get(id);
      if (!mounted) {
        return;
      }
      setState(() => _applyEntry(entry));
      unawaited(_loadTopics());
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
        setState(() => _error = 'Tidak bisa memuat jurnal.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _onChanged(String _) {
    setState(() {
      _dirty = true;
      if (!_conflict) _error = null;
      if (_saveState == _SaveState.saved) {
        _saveState = _SaveState.idle;
      }
    });
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _debounce?.cancel();
    if (_conflict || !JournalTemplate.hasOwnWords(_contentController.text)) {
      return;
    }
    _debounce = Timer(const Duration(seconds: 2), () {
      if (!mounted) {
        return;
      }
      unawaited(_persist(status: _autosaveStatus));
    });
  }

  String get _autosaveStatus {
    final entry = _entry;
    if (entry == null || entry.isDraft) {
      return 'draft';
    }
    return 'active';
  }

  Future<bool> _persist({
    required String status,
    bool popOnSuccess = false,
  }) async {
    if (!mounted) {
      return false;
    }
    if (_saving) {
      _pendingSave = true;
      _pendingStatus = status;
      _pendingPop = _pendingPop || popOnSuccess;
      return false;
    }

    final content = _contentController.text.trim();
    if (content.isEmpty) {
      setState(() {
        _error = 'Isi jurnal tidak boleh kosong.';
        _saveState = _SaveState.failed;
      });
      return false;
    }

    _debounce?.cancel();
    final titleAtSave = _titleController.text;
    final contentAtSave = _contentController.text;
    final statusAtSave = status;
    setState(() {
      _saving = true;
      _saveState = _SaveState.saving;
      _error = null;
    });

    final repository = ref.read(journalRepositoryProvider);

    try {
      if (_entry == null) {
        _idempotencyKey ??= _uuid.v4();
        final created = await repository.create(
          title: titleAtSave,
          content: contentAtSave,
          status: statusAtSave,
          idempotencyKey: _idempotencyKey,
        );
        if (!mounted) {
          return false;
        }
        _entry = created;
        _idempotencyKey = null;
      } else {
        final updated = await repository.update(
          id: _entry!.id,
          version: _entry!.version,
          title: titleAtSave,
          content: contentAtSave,
          status: statusAtSave,
        );
        if (!mounted) {
          return false;
        }
        _entry = updated;
      }

      _changed = true;
      _lastSavedAt = DateTime.now();
      _saveState = _SaveState.saved;
      _dirty = !_matchesDraft(
        titleAtSave: titleAtSave,
        contentAtSave: contentAtSave,
      );

      setState(() {});
      if (_dirty) {
        _scheduleAutosave();
      }
      if (popOnSuccess && mounted) {
        setState(() => _allowPop = true);
        context.pop(true);
      }
      return true;
    } on ApiException catch (error) {
      if (!mounted) {
        return false;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return false;
      }
      setState(() {
        _saveState = _SaveState.failed;
        if (error.isConflict || error.isPreconditionRequired) {
          _conflict = true;
          _error = 'Jurnal ini sudah diubah di tempat lain. Muat ulang sebelum menyimpan.';
        } else {
          _error = error.userMessage;
        }
      });
      return false;
    } catch (_) {
      if (mounted) {
        setState(() {
          _saveState = _SaveState.failed;
          _error =
              'Tidak bisa menyimpan jurnal. Periksa koneksi dan coba lagi.';
        });
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
        if (_pendingSave && !_conflict) {
          final nextStatus = _pendingStatus ?? _autosaveStatus;
          final pop = _pendingPop;
          _pendingSave = false;
          _pendingStatus = null;
          _pendingPop = false;
          unawaited(_persist(status: nextStatus, popOnSuccess: pop));
        }
      }
    }
  }

  bool _matchesDraft({
    required String titleAtSave,
    required String contentAtSave,
  }) {
    return _titleController.text == titleAtSave &&
        _contentController.text == contentAtSave;
  }

  Future<void> _publish() async {
    if (!JournalTemplate.hasOwnWords(_contentController.text)) {
      setState(() {
        _error = 'Tulis sesuatu sebelum menerbitkan.';
        _saveState = _SaveState.failed;
      });
      return;
    }
    await _persist(status: 'active', popOnSuccess: true);
  }

  void _useTemplate(JournalTemplate template) {
    final text = _contentController.text;
    final start = RegExp(
      '^${RegExp.escape(template.prefix)}',
      multiLine: true,
    ).firstMatch(text)?.start;
    if (start != null) {
      final end = text.indexOf('\n', start);
      _contentController.selection = TextSelection.collapsed(
        offset: end < 0 ? text.length : end,
      );
    } else {
      final base = text.trimRight();
      final next = '${base.isEmpty ? '' : '$base\n'}${template.prefix} ';
      _contentController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      _onChanged(next);
    }
    _contentFocus.requestFocus();
  }

  /// Topics are extra: a server without them leaves the page as it is.
  Future<void> _loadTopics() async {
    final entry = _entry;
    if (!mounted || entry == null || entry.pendingSync) return;
    try {
      final topics = await ref
          .read(themeRepositoryProvider)
          .forJournal(entry.remoteId ?? entry.id);
      if (mounted) setState(() => _topics = topics);
    } catch (_) {}
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// A topic belongs to a saved entry, so the page is saved first.
  Future<void> _addTopic() async {
    if (!JournalTemplate.hasOwnWords(_contentController.text)) {
      _say('Tulis dulu satu kalimat, baru beri topik.');
      return;
    }
    if (_saving) {
      _say('Tunggu sebentar, sedang menyimpan.');
      return;
    }
    if (_entry == null || _dirty) {
      if (!await _persist(status: _autosaveStatus)) return;
    }
    if (!mounted) return;
    final entry = _entry!;
    if (entry.pendingSync) {
      _say('Topik bisa ditambahkan setelah tulisan tersinkron.');
      return;
    }
    final name = await askThemeName(
      context,
      title: 'Beri topik',
      action: 'Tambah',
    );
    if (name == null || !mounted) return;
    try {
      await ref
          .read(themeRepositoryProvider)
          .add(entry.remoteId ?? entry.id, name);
      _changed = true;
      await _loadTopics();
    } on ApiException catch (error) {
      if (mounted) _say(error.userMessage);
    }
  }

  Future<void> _showTemplates() async {
    final used = JournalTemplate.usedIn(_contentController.text);
    final picked = await showModalBottomSheet<JournalTemplate>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final template in JournalTemplate.all)
                ListTile(
                  leading: CircleAvatar(
                    radius: 6,
                    backgroundColor: template.color,
                  ),
                  title: Text(template.label),
                  trailing: used.contains(template)
                      ? const Icon(AppIcons.check, size: 18)
                      : null,
                  onTap: () => Navigator.of(sheet).pop(template),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) _useTemplate(picked);
  }

  Future<void> _confirmDiscard() async {
    if (_saving) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tunggu sebentar, sedang menyimpan.')),
      );
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan perubahan?'),
        content: const Text(
          'Kamu punya perubahan yang belum diterbitkan. '
          'Simpan sebagai draf agar tidak hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('cancel'),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('discard'),
            child: const Text('Buang'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('save'),
            child: const Text('Simpan draf'),
          ),
        ],
      ),
    );

    if (!mounted || action == null || action == 'cancel') {
      return;
    }
    if (action == 'discard') {
      setState(() {
        _dirty = false;
        _allowPop = true;
      });
      context.pop(false);
      return;
    }

    final saved = await _persist(status: _autosaveStatus);
    if (saved && mounted) {
      setState(() => _allowPop = true);
      context.pop(true);
    }
  }

  Future<void> _reload() async {
    final entry = _entry;
    if (entry == null) {
      return;
    }
    if (_dirty) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Muat ulang jurnal?'),
          content: const Text(
            'Perubahan lokal yang belum disimpan akan hilang. '
            'Versi terbaru dari akunmu akan ditampilkan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Muat ulang'),
            ),
          ],
        ),
      );
      if (confirm != true) {
        return;
      }
    }

    setState(() => _loading = true);
    try {
      final latest = await ref.read(journalRepositoryProvider).get(entry.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _applyEntry(latest);
        _loading = false;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.userMessage;
        });
      }
    }
  }

  /// An existing entry that could not be fetched: there is no page to show.
  bool get _loadFailed =>
      _error != null && _entry == null && (widget.entryId ?? '').isNotEmpty;

  String get _saveLabel {
    if (_loading) {
      return 'Memuat...';
    }
    if (_conflict) {
      return 'Perlu dimuat ulang';
    }
    if (_entry?.conflict == true) {
      return 'Konflik sinkronisasi';
    }
    if (_entry?.pendingSync == true && _saveState == _SaveState.saved) {
      return 'Menunggu sinkronisasi';
    }
    final savedAt = _lastSavedAt == null
        ? ''
        : ' ${TimeOfDay.fromDateTime(_lastSavedAt!).format(context)}';
    return switch (_saveState) {
      _SaveState.saving => 'Menyimpan...',
      _SaveState.saved =>
        _entry?.isDraft == true
            ? 'Draf tersimpan$savedAt'
            : 'Tersimpan$savedAt',
      _SaveState.failed => 'Gagal menyimpan',
      _SaveState.idle =>
        _dirty
            ? 'Belum tersimpan'
            : (_entry == null ? 'Belum disimpan' : 'Draf'),
    };
  }

  Color _saveColor(BuildContext context) {
    if (_conflict || _saveState == _SaveState.failed) {
      return AppColors.error;
    }
    if (_saveState == _SaveState.saved) {
      return AppColors.success;
    }
    return AppColors.muted;
  }

  IconData get _saveIcon {
    if (_conflict || _saveState == _SaveState.failed) {
      return AppIcons.error;
    }
    if (_saveState == _SaveState.saved) {
      return AppIcons.checkCircle;
    }
    if (_saveState == _SaveState.saving) {
      return AppIcons.sync;
    }
    return _dirty ? AppIcons.edit : AppIcons.cloudCheck;
  }

  String get _writtenOn => DateFormat(
    'd MMMM yyyy',
    'id_ID',
  ).format(DateTime.tryParse(_entry?.entryDate ?? '') ?? DateTime.now());

  Future<void> _handleBack() async {
    if (_dirty || _saving) {
      await _confirmDiscard();
      return;
    }
    setState(() => _allowPop = true);
    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: _allowPop || (!_dirty && !_saving),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        await _confirmDiscard();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                  child: Row(
                    children: [
                      SoftIconButton(
                        icon: AppIcons.arrowBack,
                        tooltip: 'Kembali',
                        onPressed: _handleBack,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Center(
                          child: _SaveStatus(
                            icon: _saveIcon,
                            label: _saveLabel,
                            color: _saveColor(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _PublishButton(
                        enabled: !_saving && !_loading && !_conflict,
                        onPressed: _publish,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _loadFailed
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 14),
                                OutlinedButton(
                                  onPressed: _loadEntry,
                                  child: const Text('Coba lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextField(
                                controller: _titleController,
                                textInputAction: TextInputAction.next,
                                onChanged: _onChanged,
                                style: const TextStyle(
                                  fontFamily: 'Figtree',
                                  fontSize: 24,
                                  height: 1.25,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                  color: AppColors.ink,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'Judul (boleh kosong)',
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ditulis $_writtenOn',
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: 14),
                              if (_error != null)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorSoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _error!,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: AppColors.error,
                                              ),
                                        ),
                                      ),
                                      if (_conflict)
                                        TextButton(
                                          onPressed: _reload,
                                          child: const Text('Muat ulang'),
                                        ),
                                    ],
                                  ),
                                ),
                              Expanded(
                                child: TextField(
                                  controller: _contentController,
                                  focusNode: _contentFocus,
                                  autofocus:
                                      widget.entry == null &&
                                      widget.entryId == null,
                                  expands: true,
                                  maxLines: null,
                                  minLines: null,
                                  keyboardType: TextInputType.multiline,
                                  textAlignVertical: TextAlignVertical.top,
                                  onChanged: _onChanged,
                                  style: const TextStyle(
                                    fontFamily: 'Figtree',
                                    fontSize: 16.5,
                                    height: 1.7,
                                    color: AppColors.ink,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'Tulis apa saja.',
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    errorBorder: InputBorder.none,
                                    focusedErrorBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                if (!_loading && !_loadFailed)
                  _Tray(
                    topics: _topics,
                    onTemplates: _showTemplates,
                    onTopic: ref.watch(themeSupportProvider).value == true
                        ? _addTopic
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TemplateTextController extends TextEditingController {
  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) => JournalTemplate.span(text, style);
}

/// Openers and topics, within thumb reach above the keyboard.
class _Tray extends StatelessWidget {
  const _Tray({
    required this.topics,
    required this.onTemplates,
    required this.onTopic,
  });

  final List<ThemeRef> topics;
  final VoidCallback onTemplates;

  /// Null where topics are not available.
  final VoidCallback? onTopic;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              style: style,
              onPressed: onTemplates,
              child: const Text('Butuh pemantik?'),
            ),
            if (onTopic != null)
              TextButton(
                style: style,
                onPressed: onTopic,
                child: const Text('+ Topik'),
              ),
            for (final topic in topics) Chip(label: Text(topic.name)),
          ],
        ),
      ),
    );
  }
}

class _SaveStatus extends StatelessWidget {
  const _SaveStatus({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Figtree',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _PublishButton extends StatelessWidget {
  const _PublishButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: enabled ? onPressed : null,
      child: const Text('Terbitkan'),
    );
  }
}
