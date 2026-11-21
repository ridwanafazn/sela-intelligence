import 'package:flutter/material.dart';

/// Sort-inspired night ink and periwinkle: a soft, matte, light palette.
///
/// Off-white ground, deep navy ink, indigo actions, and periwinkle/lavender
/// tints. No glossy highlights, no colored glow, no warm cream, no yellow.
abstract final class AppColors {
  static const background = Color(0xFFF6F7FB);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF1F3F9);
  static const surfaceVariant = Color(0xFFE7EAF3);

  static const primary = Color(0xFF4051E0);
  static const primaryDeep = Color(0xFF232B6B);
  static const primaryContainer = Color(0xFFE0E5FF);
  static const onPrimaryContainer = Color(0xFF232B6B);

  static const accent = Color(0xFF6A5AE0);
  static const accentSoft = Color(0xFFE9E6FF);

  static const sky = Color(0xFFAFC3FF);
  static const skySoft = Color(0xFFEEF2FF);
  static const skyTint = Color(0xFFDDE6FF);
  static const violet = Color(0xFFC9C2FF);
  static const violetSoft = Color(0xFFF0EDFF);
  static const violetTint = Color(0xFFE4DFFF);
  static const ice = Color(0xFFD6E3FF);
  static const iceSoft = Color(0xFFEEF4FF);
  static const mint = Color(0xFFA7E8D6);
  static const mintSoft = Color(0xFFE1F8F1);
  static const mintTint = Color(0xFFDDF7EF);
  static const coral = Color(0xFFE88795);
  static const coralSoft = Color(0xFFFCE8EC);

  static const ink = Color(0xFF171B2E);
  static const muted = Color(0xFF646B80);
  static const outline = Color(0xFFDDE2EE);
  static const outlineSoft = Color(0xFFEDF0F7);

  static const success = Color(0xFF1F7A5C);
  static const warning = Color(0xFF8A5A00);
  static const error = Color(0xFFB73A4A);
  static const errorSoft = Color(0xFFFBE4E8);

  static const auroraGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF8F9FD), Color(0xFFF1F4FB), Color(0xFFF4F2FC)],
    stops: [0, 0.56, 1],
  );

  static const skyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDDE6FF), Color(0xFFC9D6FF)],
  );

  static const violetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEDE9FF), Color(0xFFDDE3FF)],
  );

  static const mintGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE1F8F1), Color(0xFFDDE6FF)],
  );

  /// Matte night-ink hero. No specular highlight, no gloss.
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF252D52), Color(0xFF161A2D)],
  );

  /// The signature "current" thread: violet, periwinkle, lavender.
  static const currentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [accent, sky, violet],
  );

  static const currentVerticalGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [accent, sky, violet],
  );

  static const cardShadow = [
    BoxShadow(color: Color(0x12171B2E), blurRadius: 24, offset: Offset(0, 10)),
  ];
}
