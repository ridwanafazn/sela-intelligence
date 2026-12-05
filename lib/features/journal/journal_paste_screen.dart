import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import 'journal_revision.dart';
import 'offline_journal_repository.dart';

/// Brings writing from elsewhere in, one piece at a time, filed under the
/// date it was written.
class JournalPasteScreen extends ConsumerStatefulWidget {
  const JournalPasteScreen({super.key});

  @override
  ConsumerState<JournalPasteScreen> createState() => _JournalPasteScreenState();
}

class _JournalPasteScreenState extends ConsumerState<JournalPasteScreen> {
  final _controller = TextEditingController();

  /// No default: dating old writing today would distort what returns.
  DateTime? _writtenOn;
  String _key = const Uuid().v4();
  bool _saving = false;
  int _saved = 0;

  bool get _hasText => _controller.text.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: today,
      initialDate: _writtenOn ?? today,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Kapan kamu menulisnya?',
    );
    if (picked != null && mounted) setState(() => _writtenOn = picked);
  }

  Future<void> _save() async {
    if (!_hasText) {
      _say('Tempel dulu tulisannya.');
      return;
    }
    final date = _writtenOn;
    if (date == null) {
      _say('Pilih dulu kira-kira kapan kamu menulisnya.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(journalRepositoryProvider)
          .create(
            content: _controller.text.trim(),
            status: 'active',
            entryDate: DateFormat('yyyy-MM-dd').format(date),
            idempotencyKey: _key,
          );
      ref.read(journalRevisionProvider.notifier).bump();
      if (!mounted) return;
      setState(() {
        _saved++;
        _controller.clear();
        _key = const Uuid().v4();
      });
      _say('Tersimpan. $_saved tulisan lama sudah masuk.');
    } on ApiException catch (error) {
      if (mounted) _say(error.userMessage);
    } catch (_) {
      if (mounted) _say('Tidak bisa menyimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Leaving asks first when pasted text has not been saved.
  Future<void> _leave() async {
    if (_saving) return;
    if (_hasText) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Buang teks yang ditempel?'),
          content: const Text('Teks ini belum disimpan.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Buang'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
      _controller.clear();
      setState(() {});
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final date = _writtenOn;
    return PopScope(
      canPop: !_hasText && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(onBack: _leave, center: const Text('Tulisan lama')),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                  children: [
                    const AccentHeading('Bawa yang sudah\npernah kamu tulis'),
                    const SizedBox(height: 6),
                    Text(
                      'Dari catatan HP, chat ke diri sendiri, atau buku yang '
                      'kamu ketik ulang.',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _controller,
                      minLines: 9,
                      maxLines: 14,
                      keyboardType: TextInputType.multiline,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Tempel di sini',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Kira-kira kapan kamu menulisnya?',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    SoftCard(
                      onTap: _pickDate,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              date == null
                                  ? 'Pilih tanggal'
                                  : DateFormat(
                                      'd MMMM yyyy',
                                      'id_ID',
                                    ).format(date),
                              style: date == null
                                  ? text.bodyMedium?.copyWith(
                                      color: AppColors.muted,
                                    )
                                  : text.titleSmall,
                            ),
                          ),
                          const Icon(
                            AppIcons.calendar,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tanggal menulis, bukan tanggal kejadiannya.',
                      style: text.labelSmall,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GradientButton(
                      label: _saving
                          ? 'Menyimpan...'
                          : 'Simpan, lalu tempel lagi',
                      onPressed: _saving ? null : _save,
                    ),
                    TextButton(
                      onPressed: _leave,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.muted,
                      ),
                      child: const Text('Sudah cukup'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
