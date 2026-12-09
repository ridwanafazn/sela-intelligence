import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../shared/widgets/gradient_button.dart';
import '../../shared/widgets/sela_ui.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'theme_detail_controller.dart';
import 'theme_models.dart';
import 'theme_widgets.dart';

/// One theme: the days it was written about, what was written, what came up
/// alongside it, and the ways to correct it.
class ThemeDetailScreen extends ConsumerStatefulWidget {
  const ThemeDetailScreen({super.key, required this.themeId, this.colour = 0});

  final String themeId;
  final int colour;

  @override
  ConsumerState<ThemeDetailScreen> createState() => _ThemeDetailScreenState();
}

class _ThemeDetailScreenState extends ConsumerState<ThemeDetailScreen> {
  static const _shown = 3;

  bool _showAll = false;
  final _window = ThemeWindow(DateTime.now());

  ThemeHue get _hue => ThemeHue.at(widget.colour);

  ThemeDetailController get _controller =>
      ref.read(themeDetailProvider(widget.themeId).notifier);

  ThemeDetail? get _theme =>
      ref.read(themeDetailProvider(widget.themeId)).value?.theme;

  void _say(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _rename() async {
    final theme = _theme!;
    final name = await askThemeName(
      context,
      title: 'Ganti nama tema',
      initial: theme.name,
    );
    if (name == null || name == theme.name || !mounted) return;
    final error = await _controller.rename(name);
    if (error != null && mounted) _say(error);
  }

  Future<void> _merge() async {
    final theme = _theme!;
    final targets = await _controller.mergeTargets();
    if (!mounted) return;
    if (targets.error != null) {
      _say(targets.error!);
      return;
    }
    final others = targets.others;
    if (others.isEmpty) {
      _say('Belum ada tema lain untuk digabung.');
      return;
    }
    final target = await showModalBottomSheet<ThemeSummary>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            children: [
              ListTile(
                title: Text('Gabungkan "${theme.name}" ke tema'),
                subtitle: const Text(
                  'Tulisannya pindah, nama ini tidak dipakai lagi.',
                ),
              ),
              for (final other in others)
                ListTile(
                  title: Text(other.name),
                  trailing: Text('${other.entryCount} tulisan'),
                  onTap: () => Navigator.of(sheet).pop(other),
                ),
            ],
          ),
        ),
      ),
    );
    if (target == null || !mounted) return;
    final error = await _controller.merge(target.id);
    if (!mounted) return;
    if (error != null) {
      _say(error);
    } else {
      context.pushReplacement('/themes/${target.id}?color=${widget.colour}');
    }
  }

  Future<void> _delete() async {
    final theme = _theme!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus tema "${theme.name}"?'),
        content: const Text(
          'Tema ini dilepas dari semua tulisan dan tidak dibuat lagi oleh AI. '
          'Tulisanmu tidak ikut terhapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final error = await _controller.delete();
    if (!mounted) return;
    if (error != null) {
      _say(error);
    } else {
      context.pop();
    }
  }

  /// An insight about this theme, over the time it has been written about.
  Future<void> _ask() async {
    final result = await _controller.ask();
    if (!mounted) return;
    switch (result) {
      case ThemeAskCreated(:final insightId):
        await context.push('/insights/$insightId');
      case ThemeAskMessage(:final message):
        if (message.isNotEmpty) _say(message);
    }
  }

  Future<void> _openEntry(ThemeEntry entry) async {
    await context.push('/journal/${entry.journalId}');
    if (mounted) await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    final state =
        ref.watch(themeDetailProvider(widget.themeId)).value ??
        const ThemeDetailState();
    final theme = state.theme;
    final error = state.error;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              center: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _hue.tint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '● Tema',
                  style: TextStyle(color: _hue.ink, fontSize: 12.5),
                ),
              ),
              actions: [
                if (theme == null)
                  const SizedBox(width: 48)
                else
                  PopupMenuButton<String>(
                    tooltip: 'Betulkan tema',
                    style: SoftIconButton.style,
                    icon: const Icon(AppIcons.more),
                    onSelected: (value) => switch (value) {
                      'rename' => _rename(),
                      'merge' => _merge(),
                      _ => _delete(),
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'rename', child: Text('Ganti nama')),
                      PopupMenuItem(value: 'merge', child: Text('Gabungkan')),
                      PopupMenuItem(value: 'delete', child: Text('Hapus tema')),
                    ],
                  ),
              ],
            ),
            Expanded(
              child: error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(error, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _controller.reload,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : theme == null
                  ? const Center(child: CircularProgressIndicator())
                  : _body(context, theme, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    ThemeDetail theme,
    ThemeDetailState state,
  ) {
    final text = Theme.of(context).textTheme;
    final entries = [...theme.entries]
      ..sort((a, b) => b.date.compareTo(a.date));
    final count = entries.length;
    final together = <String, (String, int)>{};
    for (final entry in entries) {
      for (final other in entry.themes) {
        if (other.id == theme.id) continue;
        together[other.id] = (other.name, (together[other.id]?.$2 ?? 0) + 1);
      }
    }
    final top = together.values.toList()..sort((a, b) => b.$2.compareTo(a.$2));
    final visible = _showAll ? entries : entries.take(_shown).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      children: [
        AccentHeading(
          count > 1
              ? '*${theme.name}* sering kamu datangi lagi'
              : '*${theme.name}* baru sekali kamu tulis',
          accent: _hue.ink,
        ),
        const SizedBox(height: 4),
        Text(themeSummaryLine(entries), style: text.bodySmall),
        const SizedBox(height: 12),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hari kamu menulisnya', style: text.titleMedium),
              const SizedBox(height: 8),
              _MonthGrid(
                window: _window,
                hits: {for (final e in entries) DateUtils.dateOnly(e.date)},
                written: state.writtenDays,
                hue: _hue,
              ),
            ],
          ),
        ),
        if (entries.isNotEmpty) ...[
          const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final entry in visible)
                  InkWell(
                    onTap: () => _openEntry(entry),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: MediaQuery.textScalerOf(context).scale(52),
                              child: Text(
                                shortDate(entry.date),
                                style: text.labelSmall?.copyWith(
                                  color: _hue.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                entry.excerpt,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (count > _shown)
                  TextButton(
                    onPressed: () => setState(() => _showAll = !_showAll),
                    child: Text(
                      _showAll ? 'Ringkas' : 'Lihat semua ($count tulisan)',
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (top.isNotEmpty) ...[
          const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Muncul bersama', style: text.titleMedium),
                for (final (name, times) in top.take(3))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(name, style: text.bodySmall),
                        ),
                        Expanded(
                          flex: 5,
                          child: LinearProgressIndicator(
                            value: times / count,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                            color: _hue.fill,
                            backgroundColor: AppColors.background,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text('$times/$count', style: text.labelSmall),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (count > 1) ...[
          const SizedBox(height: 14),
          GradientButton(
            label: state.asking ? 'Memproses...' : 'Tanya kenapa ini kembali',
            onPressed: state.asking ? null : _ask,
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Bukan tema yang pas? Ganti nama, gabungkan, atau hapus dari menu '
          'di atas.',
          textAlign: TextAlign.center,
          style: text.labelSmall,
        ),
      ],
    );
  }
}

/// A plain count of what is there; it draws no conclusion.
String themeSummaryLine(List<ThemeEntry> newestFirst) {
  final count = newestFirst.length;
  if (count == 0) return 'Belum ada tulisan dengan tema ini.';
  final first = newestFirst.last.date;
  if (count == 1) return 'Kamu menulisnya pada ${shortDate(first)}.';
  final days = {
    for (final entry in newestFirst) DateUtils.dateOnly(entry.date),
  };
  if (days.length == 1) {
    return 'Kamu menulis soal ini $count kali, semuanya pada '
        '${shortDate(first)}.';
  }
  // Fewer than three different days cannot show an "always".
  if (days.length >= 3 && days.every((day) => day.weekday == first.weekday)) {
    final day = DateFormat('EEEE', 'id_ID').format(first);
    return 'Kamu menulis soal ini $count kali, selalu hari $day.';
  }
  return 'Kamu menulis soal ini $count kali sejak ${shortDate(first)}.';
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.window,
    required this.hits,
    required this.written,
    required this.hue,
  });

  final ThemeWindow window;
  final Set<DateTime> hits;
  final Set<DateTime> written;
  final ThemeHue hue;

  static const _otherDay = Color(0xFFCFD8EE);

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.labelSmall;
    final count = [
      for (var i = 0; i < ThemeWindow.days; i++)
        if (hits.contains(window.day(i))) 1,
    ].length;

    Widget cell(int index) {
      final day = window.day(index);
      final hit = hits.contains(day);
      final future = day.isAfter(window.today);
      return Expanded(
        child: Container(
          margin: const EdgeInsets.all(2),
          constraints: const BoxConstraints(minHeight: 26),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hit
                ? hue.fill
                : written.contains(day)
                ? _otherDay
                : AppColors.background.withValues(alpha: future ? 0.4 : 1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${day.day}',
            style: label?.copyWith(
              fontSize: 11,
              fontWeight: hit ? FontWeight.w700 : FontWeight.w500,
              color: hit
                  ? Colors.white
                  : future
                  ? AppColors.outline
                  : AppColors.muted,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Ditulis pada $count hari dalam 4 minggu terakhir.',
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            children: [
              for (final day in const ['S', 'S', 'R', 'K', 'J', 'S', 'M'])
                Expanded(
                  child: Center(child: Text(day, style: label)),
                ),
            ],
          ),
          for (var week = 0; week < 4; week++)
            Row(children: [for (var d = 0; d < 7; d++) cell(week * 7 + d)]),
        ],
      ),
    );
  }
}
