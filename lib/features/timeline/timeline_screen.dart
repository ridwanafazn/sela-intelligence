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
import 'findings.dart';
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

  /// A moment up close, with the way back to what it was read from.
  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    LifeMoment moment, {
    required String caption,
  }) async {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
    final writing = moment.source == 'journal' ? moment.sourceId : null;
    final action = await showModalBottomSheet<_Action>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(caption, style: muted),
              const SizedBox(height: 4),
              Text(moment.title, style: theme.textTheme.titleLarge),
              if (moment.note != null) ...[
                const SizedBox(height: 6),
                Text(moment.note!, style: theme.textTheme.bodyMedium),
              ],
              if (moment.source != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Diisi SELA dari '
                  '${fillSourceNames[moment.source] ?? moment.source}',
                  style: muted,
                ),
              ],
              const SizedBox(height: 14),
              if (writing != null) ...[
                GradientButton(
                  label: 'Buka tulisannya',
                  icon: AppIcons.journal,
                  onPressed: () => Navigator.pop(sheet, _Action.read),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                onPressed: () => Navigator.pop(sheet, _Action.change),
                child: const Text('Ubah atau hapus'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case _Action.read:
        await context.push('/journal/$writing');
      case _Action.change:
        await edit(context, ref, moment);
      case null:
        break;
    }
  }

  /// [items] come latest year first.
  Widget _line(
    BuildContext context,
    WidgetRef ref,
    List<LifeMoment> items,
    DateTime? born,
  ) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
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
    (Color, Color) colorOf(String? stage) => stage == null
        ? (AppColors.primary, AppColors.primaryContainer)
        : _stageColors[stages.indexOf(stage) % _stageColors.length];
    final now = DateTime.now();
    final age = born == null
        ? null
        : now.year -
              born.year -
              (now.isBefore(DateTime(now.year, born.month, born.day)) ? 1 : 0);
    int? ageIn(int year) =>
        born == null || year < born.year ? null : year - born.year;

    final years = <int, List<int>>{};
    for (var index = 0; index < items.length; index++) {
      years.putIfAbsent(items[index].year, () => []).add(index);
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        embedded ? 18 : 20,
        14,
        embedded ? 18 : 20,
        embedded ? MediaQuery.paddingOf(context).bottom + 16 : 40,
      ),
      children: [
        if (age != null) Text('Sekarang $age tahun', style: muted),
        if (born == null)
          Text(
            'Isi tanggal lahir di Edit profil untuk melihat usiamu di tiap '
            'tahun.',
            style: muted,
          ),
        const SizedBox(height: 10),
        if (items.isEmpty) ...[
          Text('Garis hidupmu masih kosong.', style: muted),
          const SizedBox(height: 10),
          GradientButton(
            label: 'Tambah momen',
            icon: AppIcons.plus,
            onPressed: () => edit(context, ref),
          ),
        ] else ...[
          for (final (index, finding) in findings(
            items,
            during,
            bornYear: born?.year,
          ).indexed)
            _FindingTile(finding, _stageColors[index % _stageColors.length]),
          if (stages.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final stage in stages) _StageTag(stage, colorOf(stage)),
              ],
            ),
          ],
          const SizedBox(height: 16),
          for (final entry in years.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 48,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${entry.key}',
                            style: theme.textTheme.labelMedium,
                          ),
                          if (ageIn(entry.key) != null)
                            Text('${ageIn(entry.key)} th', style: muted),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final index in entry.value)
                          _MomentChip(
                            moment: items[index],
                            color: colorOf(during[index]),
                            onTap: () => _open(
                              context,
                              ref,
                              items[index],
                              caption: [
                                '${entry.key}',
                                if (ageIn(entry.key) != null)
                                  '${ageIn(entry.key)} tahun',
                                ?during[index],
                              ].join(' · '),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (items.any((item) => item.source != null))
            Row(
              children: [
                const Icon(AppIcons.sparkle, size: 14, color: AppColors.muted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text('diisi SELA · ketuk untuk membuka', style: muted),
                ),
              ],
            ),
          const SizedBox(height: 16),
          const _Conclusion(),
        ],
        const FillSources(),
      ],
    );
  }
}

enum _Action { read, change }

class _FindingTile extends StatelessWidget {
  const _FindingTile(this.finding, this.color);

  final Finding finding;
  final (Color, Color) color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.$2,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              finding.figure,
              style: theme.textTheme.titleLarge?.copyWith(color: color.$1),
            ),
          ),
          Expanded(
            child: Text(finding.meaning, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _MomentChip extends StatelessWidget {
  const _MomentChip({
    required this.moment,
    required this.color,
    required this.onTap,
  });

  final LifeMoment moment;
  final (Color, Color) color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.$2,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (moment.source != null) ...[
                Icon(AppIcons.sparkle, size: 13, color: color.$1),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  moment.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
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
      padding: const EdgeInsets.only(bottom: 8),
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
    return Container(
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
