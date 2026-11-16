import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'journal_models.dart';
import 'journal_repository.dart';

enum _SaveState { idle, saving, saved, failed }

class JournalEditorScreen extends ConsumerStatefulWidget {
  const JournalEditorScreen({super.key, this.entry, this.entryId});

  final JournalEntry? entry;
  final String? entryId;

  @override
  ConsumerState<JournalEditorScreen> createState() =>
      _JournalEditorScreenState();
}

class _JournalEditorScreenState extends ConsumerState<JournalEditorScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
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

  bool get _isNew => _entry == null;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    if (entry != null) {
      _applyEntry(entry);
    } else if ((widget.entryId ?? '').isNotEmpty) {
      _loading = true;
      Future.microtask(_loadEntry);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _titleController.dispose();
    _contentController.dispose();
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
      if (_saveState == _SaveState.saved) {
        _saveState = _SaveState.idle;
      }
    });
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _debounce?.cancel();
    if (_conflict || _contentController.text.trim().isEmpty) {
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
        await ref.read(authControllerProvider.notifier).logout();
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
    if (_contentController.text.trim().isEmpty) {
      setState(() {
        _error = 'Tulis sesuatu sebelum menerbitkan.';
        _saveState = _SaveState.failed;
      });
      return;
    }
    await _persist(status: 'active', popOnSuccess: true);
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
          'Anda punya perubahan yang belum diterbitkan. '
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
            'Versi terbaru dari server akan ditampilkan.',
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

  String get _saveLabel {
    if (_loading) {
      return 'Memuat...';
    }
    if (_conflict) {
      return 'Perlu dimuat ulang';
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
      return Icons.error_outline;
    }
    if (_saveState == _SaveState.saved) {
      return Icons.check_circle_outline;
    }
    if (_saveState == _SaveState.saving) {
      return Icons.sync;
    }
    return _dirty ? Icons.edit_outlined : Icons.cloud_done_outlined;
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
        appBar: AppBar(
          title: Text(_isNew ? 'Tulis jurnal' : 'Edit jurnal'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _saving || _loading || _conflict ? null : _publish,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Terbitkan'),
              ),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _entry == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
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
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(_saveIcon, size: 15, color: _saveColor(context)),
                          const SizedBox(width: 6),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: Text(
                              _saveLabel,
                              key: ValueKey(_saveLabel),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: _saveColor(context),
                              ),
                            ),
                          ),
                          if (_conflict) ...[
                            const SizedBox(width: 4),
                            TextButton(
                              onPressed: _reload,
                              child: const Text('Muat ulang'),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        onChanged: _onChanged,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontFamily: 'Lora',
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Judul (opsional)',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      Container(
                        width: 34,
                        height: 2,
                        margin: const EdgeInsets.only(top: 10, bottom: 12),
                        color: AppColors.clay,
                      ),
                      if (_error != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      Expanded(
                        child: TextField(
                          controller: _contentController,
                          expands: true,
                          maxLines: null,
                          minLines: null,
                          textAlignVertical: TextAlignVertical.top,
                          onChanged: _onChanged,
                          style: const TextStyle(
                            fontFamily: 'Lora',
                            fontSize: 18,
                            height: 1.7,
                            color: AppColors.ink,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Apa yang ingin Anda catat hari ini?',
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
      ),
    );
  }
}
