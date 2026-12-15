import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'fill_sources.dart';
import 'timeline_controller.dart';
import 'timeline_models.dart';

/// Stage colours, each readable on its own tint.
const _stageColors = [
  (AppColors.mint, AppColors.mintSoft),
  (AppColors.violet, AppColors.violetSoft),
  (AppColors.coral, AppColors.coralSoft),
  (AppColors.primary, AppColors.primaryContainer),
];

const _stageSuggestions = [
  'Masa kecil',
  'Sekolah',
  'Kuliah',
  'Awal bekerja',
  'Bekerja',
  'Berkeluarga',
];

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key, this.embedded = false});

  /// Inside the Pola tab, which has its own header.
  final bool embedded;

  Future<void> edit(
    BuildContext context,
    WidgetRef ref, [
    LifeMoment? moment,
  ]) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<_Result>(
      context: context,
      builder: (_) => _MomentDialog(moment: moment),
    );
    if (result == null) return;
    final notifier = ref.read(timelineProvider.notifier);
    final error = result.draft == null
        ? await notifier.remove(moment!.id)
        : await notifier.save(result.draft!, id: moment?.id);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moments = ref.watch(timelineProvider);
    final birthDate = ref.watch(
      authControllerProvider.select((auth) => auth.me?.profile.birthDate),
    );
    final born = DateTime.tryParse(birthDate ?? '');
    // Watched here so it stays alive while the screen is open.
    final filling = ref.watch(fillProvider).value;
    final body = moments.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: SoftCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error is ApiException
                    ? error.userMessage
                    : 'Tidak bisa memuat garis hidup.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.invalidate(timelineProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
      data: (items) => items.isEmpty && filling == null
          ? _empty(context, ref)
          : _line(context, ref, items, born),
    );
    if (embedded) return body;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              TopBar(
                center: const Text('Garis hidupku'),
                actions: [
                  SoftIconButton(
                    icon: AppIcons.plus,
                    tooltip: 'Tambah momen',
                    onPressed: () => edit(context, ref),
                  ),
                ],
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, WidgetRef ref) => EmptyState(
    icon: AppIcons.sparkle,
    title: 'Belum ada momen',
    message:
        'Tandai hal yang membentukmu: pindah, lulus, mulai bekerja, atau apa '
        'pun yang menurutmu penting. Tahunnya boleh kira-kira.',
    action: GradientButton(
      label: 'Tambah momen',
      icon: AppIcons.plus,
      onPressed: () => edit(context, ref),
    ),
  );

  /// [items] come latest year first.
  Widget _line(
    BuildContext context,
    WidgetRef ref,
    List<LifeMoment> items,
    DateTime? born,
  ) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: AppColors.muted,
      height: 1.5,
    );
    // A moment without a stage belongs to the stage that was going on, so
    // walk in the order life went. Colours follow that order too.
    final stages = <String>[];
    final during = List<String?>.filled(items.length, null);
    for (var index = items.length - 1; index >= 0; index--) {
      final own = items[index].stage;
      if (own != null && !stages.contains(own)) stages.add(own);
      during[index] =
          own ?? (index + 1 < items.length ? during[index + 1] : null);
    }
    final now = DateTime.now();
    final age = born == null
        ? null
        : now.year -
              born.year -
              (now.isBefore(DateTime(now.year, born.month, born.day)) ? 1 : 0);
    final summary = [
      if (age != null) '$age tahun',
      ?during.firstOrNull,
    ].join(', ');

    final rows = <Widget>[];
    for (final (index, item) in items.indexed) {
      final stage = during[index];
      final color = stage == null
          ? (AppColors.primary, AppColors.primaryContainer)
          : _stageColors[stages.indexOf(stage) % _stageColors.length];
      if (stage != null && (index == 0 || during[index - 1] != stage)) {
        rows.add(_StageTag(stage, color));
      }
      rows.add(
        _MomentRow(
          moment: item,
          age: born == null || item.year < born.year
              ? null
              : item.year - born.year,
          color: color.$1,
          last: index == items.length - 1,
          onTap: () => edit(context, ref, item),
        ),
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        embedded ? 18 : 20,
        14,
        embedded ? 18 : 20,
        embedded ? MediaQuery.paddingOf(context).bottom + 16 : 40,
      ),
      children: [
        if (summary.isNotEmpty) Text('Sekarang: $summary', style: muted),
        if (born == null)
          Text(
            'Isi tanggal lahir di Edit profil untuk melihat usiamu di tiap '
            'tahun.',
            style: muted,
          ),
        const SizedBox(height: 14),
        if (items.isEmpty) ...[
          Text('Garis hidupmu masih kosong.', style: muted),
          const SizedBox(height: 10),
          GradientButton(
            label: 'Tambah momen',
            icon: AppIcons.plus,
            onPressed: () => edit(context, ref),
          ),
        ] else
          const _Conclusion(),
        ...rows,
        const FillSources(),
      ],
    );
  }
}

/// Where the person is now, in one sentence, from this week's insight.
class _Conclusion extends ConsumerWidget {
  const _Conclusion();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insight = ref.watch(weeklyConclusionProvider);
    if (insight.isLoading) return const SizedBox.shrink();
    final latest = insight.value;
    if (latest == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => context.push('/insights/schedule'),
          child: const Text('Atur insight mingguan untuk kesimpulan pekan ini'),
        ),
      );
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: SoftCard(
        onTap: () => context.push('/insights/${latest.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pekan ini',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(latest.title, style: theme.textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}

class _StageTag extends StatelessWidget {
  const _StageTag(this.stage, this.color);

  final String stage;
  final (Color, Color) color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: color.$2,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          stage,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: color.$1),
        ),
      ),
    );
  }
}

class _MomentRow extends StatelessWidget {
  const _MomentRow({
    required this.moment,
    required this.age,
    required this.color,
    required this.last,
    required this.onTap,
  });

  final LifeMoment moment;
  final int? age;
  final Color color;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 46,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${moment.year}', style: theme.textTheme.labelMedium),
                  if (age != null) Text('$age th', style: muted),
                ],
              ),
            ),
            SizedBox(
              width: 22,
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: AppColors.surfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(moment.title, style: theme.textTheme.bodyLarge),
                    if (moment.note != null) Text(moment.note!, style: muted),
                    if (moment.source != null)
                      Text(
                        'Diisi SELA dari '
                        '${fillSourceNames[moment.source] ?? moment.source}',
                        style: muted,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A null [draft] means remove.
class _Result {
  const _Result(this.draft);

  final MomentDraft? draft;
}

class _MomentDialog extends StatefulWidget {
  const _MomentDialog({this.moment});

  final LifeMoment? moment;

  @override
  State<_MomentDialog> createState() => _MomentDialogState();
}

class _MomentDialogState extends State<_MomentDialog> {
  late final _title = TextEditingController(text: widget.moment?.title);
  late final _year = TextEditingController(
    text: '${widget.moment?.year ?? DateTime.now().year}',
  );
  late final _stage = TextEditingController(text: widget.moment?.stage);
  late final _note = TextEditingController(text: widget.moment?.note);
  String? _titleError;
  String? _yearError;
  bool _removing = false;

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    _stage.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    final year = int.tryParse(_year.text);
    setState(() {
      _titleError = title.isEmpty ? 'Tulis momennya.' : null;
      _yearError = year == null || year < 1900 || year > DateTime.now().year
          ? 'Antara 1900 dan tahun ini.'
          : null;
    });
    if (_titleError != null || _yearError != null) return;
    String? optional(TextEditingController field) =>
        field.text.trim().isEmpty ? null : field.text.trim();
    Navigator.pop(
      context,
      _Result(
        MomentDraft(
          year: year!,
          title: title,
          stage: optional(_stage),
          note: optional(_note),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.moment != null;
    if (_removing) {
      return AlertDialog(
        title: const Text('Hapus momen ini?'),
        content: Text(widget.moment!.title),
        actions: [
          TextButton(
            onPressed: () => setState(() => _removing = false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, const _Result(null)),
            child: const Text('Hapus'),
          ),
        ],
      );
    }
    return AlertDialog(
      title: Text(editing ? 'Ubah momen' : 'Momen baru'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _title,
            autofocus: widget.moment == null,
            maxLength: 120,
            decoration: InputDecoration(
              labelText: 'Apa yang terjadi',
              errorText: _titleError,
            ),
          ),
          TextField(
            controller: _year,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: InputDecoration(
              labelText: 'Tahun',
              errorText: _yearError,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _stage,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Babak (opsional)'),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final stage in _stageSuggestions)
                ActionChip(
                  label: Text(stage),
                  onPressed: () => _stage.text = stage,
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
      actions: [
        if (editing)
          TextButton(
            onPressed: () => setState(() => _removing = true),
            child: const Text('Hapus'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}
