import 'package:flutter/material.dart';

/// Light, cool and flat, with colour doing jobs: one cobalt for the shell,
/// actions and the thread, and four line colours for the writing templates.
/// No gradients, gloss, blur or shadows.
abstract final class AppColors {
  static const background = Color(0xFFF4F7FD);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFEAF0FB);
  static const surfaceVariant = Color(0xFFDEE7F8);

  static const primary = Color(0xFF1A47D1);
  static const primaryDeep = Color(0xFF0E2A86);
  static const primaryContainer = Color(0xFFDCE6FF);
  static const onPrimaryContainer = Color(0xFF0E2A86);

  /// Secondary text on the cobalt field.
  static const onPrimaryMuted = Color(0xFFCBD8FF);

  static const accent = primary;
  static const accentSoft = Color(0xFFE6EDFF);

  static const sky = Color(0xFF8FB0FF);
  static const skySoft = Color(0xFFEAF0FB);
  static const skyTint = primaryContainer;
  static const violet = Color(0xFF5B3FB8);
  static const violetSoft = Color(0xFFEDE8FB);
  static const violetTint = violetSoft;
  static const ice = Color(0xFFD3E1FF);
  static const iceSoft = Color(0xFFEAF0FB);
  static const mint = Color(0xFF0A7A4F);
  static const mintSoft = Color(0xFFDDF3E9);
  static const mintTint = mintSoft;
  static const coral = Color(0xFFBC2347);
  static const coralSoft = Color(0xFFFCE5EB);

  /// The four writing templates. Each reads at 4.5:1 on white and on its tint.
  static const lineDrain = Color(0xFFB51E55);
  static const lineDrainSoft = Color(0xFFFCE4ED);
  static const lineHelp = Color(0xFF08704A);
  static const lineHelpSoft = Color(0xFFDDF3E9);
  static const lineGrateful = Color(0xFF00677F);
  static const lineGratefulSoft = Color(0xFFDAF0F6);
  static const lineLoop = Color(0xFF5436AE);
  static const lineLoopSoft = Color(0xFFEBE6FB);

  static const ink = Color(0xFF0E1A38);
  static const muted = Color(0xFF4D5977);
  static const outline = Color(0xFFD3DCEF);
  static const outlineSoft = Color(0xFFE3E9F6);

  static const success = Color(0xFF08704A);
  static const warning = Color(0xFF855100);
  static const error = Color(0xFFBC2347);
  static const errorSoft = Color(0xFFFCE5EB);
}
