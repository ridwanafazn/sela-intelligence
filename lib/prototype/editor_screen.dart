import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'fixtures.dart';
import 'tone.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, this.entry, this.prompt});

  final Entry? entry;

  /// A writing prompt or reflection question to start the page with.
  final String? prompt;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final _title = TextEditingController(text: widget.entry?.title);
  late final _body = _PromptController(headings: [...prompts, ?widget.prompt]);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _body.text = widget.entry?.body ?? '';
    final prompt = widget.prompt;
    if (prompt != null) _addPrompt(prompt);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _addPrompt(String prompt) {
    final before = _body.text.trimRight();
    final text = '${before.isEmpty ? '' : '$before\n\n'}$prompt\n';
    _body.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _focus.requestFocus();
  }

  /// Leaving keeps the page; an empty new page is simply dropped.
  void _close() {
    final title = _title.text.trim();
    final body = _body.text.trim();
    var entry = widget.entry;
    if (entry == null && (title.isNotEmpty || body.isNotEmpty)) {
      entry = Entry(
        'n${DateTime.now().microsecondsSinceEpoch}',
        today,
        title,
        body,
      );
    } else if (entry != null) {
      entry
        ..title = title
        ..body = body;
    }
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    final c = Tone.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: _close,
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(widget.entry == null ? 'Jurnal baru' : 'Ubah jurnal'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: TextButton(
                onPressed: _close,
                child: const Text('Selesai'),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Container(
                    decoration: c.card,
                    width: double.infinity,
                    child: ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        Text(
                          DateFormat(
                            'EEEE, d MMMM y',
                            'id_ID',
                          ).format(widget.entry?.date ?? today),
                          style: c.text(12, color: c.muted),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _title,
                          minLines: 1,
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          style: c.text(18, weight: 600, height: 1.3),
                          decoration: InputDecoration.collapsed(
                            hintText: 'Judul, kalau mau',
                            hintStyle: c.text(
                              18,
                              weight: 500,
                              color: c.muted,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Divider(),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _body,
                          focusNode: _focus,
                          // A new page is ready to type.
                          autofocus: widget.entry == null,
                          minLines: 8,
                          maxLines: null,
                          textCapitalization: TextCapitalization.sentences,
                          style: c.text(15, height: 1.55),
                          decoration: InputDecoration.collapsed(
                            hintText: 'Tulis apa adanya.',
                            hintStyle: c.text(15, height: 1.55, color: c.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Calm toolbar above the keyboard: only prompts.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Row(
                  children: [
                    for (final prompt in prompts)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: OutlinedButton.icon(
                          onPressed: () => _addPrompt(prompt),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 30),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: Text(prompt.replaceAll(':', '')),
                        ),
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

/// Tints prompt lines. The text stays plain text.
class _PromptController extends TextEditingController {
  _PromptController({required this.headings});

  final List<String> headings;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final tint = Tone.of(context).tint;
    final lines = text.split('\n');
    return TextSpan(
      style: style,
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          TextSpan(
            text: lines[i],
            style: headings.contains(lines[i].trim())
                ? TextStyle(backgroundColor: tint)
                : null,
          ),
          if (i < lines.length - 1) const TextSpan(text: '\n'),
        ],
      ],
    );
  }
}
