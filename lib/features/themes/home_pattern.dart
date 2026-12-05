import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'theme_models.dart';
import 'theme_widgets.dart';

/// Entries needed before the home card says anything about what returns.
const patternThreshold = 3;

/// The home card: what keeps coming back, or what is still needed before it
/// can say anything.
class HomePattern extends StatelessWidget {
  const HomePattern({
    super.key,
    required this.overview,
    required this.window,
    required this.writtenDays,
    required this.readByAi,
    required this.onTheme,
    required this.onFix,
    this.consent,
  });

  final ThemeOverview overview;
  final ThemeWindow window;

  /// Days with an entry, drawn while there is no theme to show yet.
  final List<ThemeMark> writtenDays;
  final bool readByAi;
  final void Function(ThemeSummary theme, int colour) onTheme;
  final VoidCallback onFix;

  /// The permission question, shown inside the card until it is answered.
  final Widget? consent;

  static bool ready(ThemeOverview overview) =>
      overview.journalCount >= patternThreshold &&
      overview.recurring.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (!ready(overview)) return _waiting();
    final themes = overview.recurring.take(3).toList();
    return PatternCard(
      children: [
        PatternHead('4 minggu terakhir', '${overview.journalCount} tulisan'),
        for (var i = 0; i < themes.length; i++)
          PatternRow(
            name: themes[i].name,
            detail:
                '${themes[i].entryCount} tulisan · '
                'terakhir ${shortDate(themes[i].lastDate)}',
            marks: themes[i].entries,
            window: window,
            hue: ThemeHue.at(i),
            onTap: () => onTheme(themes[i], i),
          ),
        _axis(),
        const Divider(color: AppColors.deepLine, height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                readByAi
                    ? 'Tema dibaca AI dari tulisanmu'
                    : 'Dari topik di tulisanmu',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.onDeepMuted,
                ),
              ),
            ),
            TextButton(
              onPressed: onFix,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.only(left: 12),
                minimumSize: const Size(48, 40),
              ),
              child: const Text('Betulkan'),
            ),
          ],
        ),
        ?consent,
      ],
    );
  }

  Widget _waiting() {
    final count = overview.journalCount;
    final enough = count >= patternThreshold;
    return PatternCard(
      children: [
        PatternHead(
          'Yang sering kembali',
          enough ? '$count tulisan' : '$count dari $patternThreshold tulisan',
        ),
        PatternRow(
          name: enough ? 'Belum ada yang kembali' : 'Belum kelihatan',
          detail: enough
              ? 'perlu 2 kali'
              : '${patternThreshold - count} tulisan lagi',
          marks: writtenDays,
          window: window,
          hue: ThemeHue.at(0),
        ),
        ?consent,
      ],
    );
  }

  Widget _axis() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (final label in [window.startLabel, 'hari ini'])
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.onDeepFaint),
        ),
    ],
  );
}

/// Asks once whether AI may read entries for themes.
class ThemeConsentCard extends StatelessWidget {
  const ThemeConsentCard({
    super.key,
    required this.onAllow,
    required this.onManual,
    this.busy = false,
  });

  final VoidCallback onAllow;
  final VoidCallback onManual;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Boleh AI membaca tulisanmu untuk mencari temanya?',
            style: text.titleSmall,
          ),
          const SizedBox(height: 3),
          Text(
            'Tulisan yang sudah ada ikut dibaca, paling banyak 30 terbaru. '
            'Izin ini hanya untuk tema dan bisa dimatikan di Privasi.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton(
                onPressed: busy ? null : onAllow,
                child: const Text('Izinkan'),
              ),
              TextButton(
                onPressed: busy ? null : onManual,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.background,
                  foregroundColor: AppColors.ink,
                ),
                child: const Text('Aku beri topik sendiri'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
