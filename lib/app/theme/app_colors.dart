import 'package:flutter/material.dart';

/// Light and cool: a pale blue ground, white cards that lift off it, one cobalt
/// for actions, a deep navy for the pattern card, and four theme colours.
/// No gradients, gloss or blur.
abstract final class AppColors {
  static const background = Color(0xFFEFF3FA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFE6ECF8);
  static const surfaceVariant = Color(0xFFDDE4F3);

  static const primary = Color(0xFF2449D8);
  static const primaryDeep = Color(0xFF16224D);
  static const primaryContainer = Color(0xFFE1E8FB);
  static const onPrimaryContainer = Color(0xFF16224D);

  /// The navy card and what sits on it.
  static const deep = Color(0xFF16224D);
  static const deep2 = Color(0xFF222F61);
  static const deepLine = Color(0xFF2A3A72);
  static const onDeepMuted = Color(0xFFAEBBE6);
  static const onDeepFaint = Color(0xFF8FA0D6);

  static const accent = primary;
  static const accentSoft = Color(0xFFE1E8FB);

  static const sky = Color(0xFF8FB0FF);
  static const skySoft = Color(0xFFE6ECF8);
  static const skyTint = primaryContainer;
  static const violet = Color(0xFF5233B0);
  static const violetSoft = Color(0xFFECE7FD);
  static const violetTint = violetSoft;
  static const ice = Color(0xFFD3E1FF);
  static const iceSoft = Color(0xFFE6ECF8);
  static const mint = Color(0xFF07704C);
  static const mintSoft = Color(0xFFDFF5EC);
  static const mintTint = mintSoft;
  static const coral = Color(0xFFB01E52);
  static const coralSoft = Color(0xFFFDE7EE);

  /// The four writing openers. Each reads at 4.5:1 on white and on its tint.
  static const lineDrain = Color(0xFFB01E52);
  static const lineDrainSoft = Color(0xFFFDE7EE);
  static const lineHelp = Color(0xFF07704C);
  static const lineHelpSoft = Color(0xFFDFF5EC);
  static const lineGrateful = Color(0xFF036578);
  static const lineGratefulSoft = Color(0xFFDEF3F8);
  static const lineLoop = Color(0xFF5233B0);
  static const lineLoopSoft = Color(0xFFECE7FD);

  static const ink = Color(0xFF101A36);
  static const muted = Color(0xFF5C6783);
  static const outline = Color(0xFFD3DCEF);
  static const outlineSoft = Color(0xFFE3E9F4);

  static const success = Color(0xFF07704C);
  static const warning = Color(0xFF855100);
  static const error = Color(0xFFB01E52);
  static const errorSoft = Color(0xFFFDE7EE);
}

/// A theme's colour: [fill] marks days, [ink] writes its name, [tint] backs it.
class ThemeHue {
  const ThemeHue(this.fill, this.ink, this.tint);

  final Color fill;
  final Color ink;
  final Color tint;

  static const all = [
    ThemeHue(Color(0xFFF0527E), Color(0xFFB01E52), Color(0xFFFDE7EE)),
    ThemeHue(Color(0xFF22B8D6), Color(0xFF036578), Color(0xFFDEF3F8)),
    ThemeHue(Color(0xFF8B6CF0), Color(0xFF5233B0), Color(0xFFECE7FD)),
    ThemeHue(Color(0xFF22BD87), Color(0xFF07704C), Color(0xFFDFF5EC)),
  ];

  /// By place in the theme list, so neighbours never share a colour.
  static ThemeHue at(int index) => all[index % all.length];
}

abstract final class AppShadows {
  /// Tint of the lift under cards and round buttons.
  static const color = Color(0x4016224D);

  static const soft = [
    BoxShadow(color: Color(0x0D16224D), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(
      color: Color(0x3816224D),
      blurRadius: 22,
      spreadRadius: -12,
      offset: Offset(0, 8),
    ),
  ];
}
