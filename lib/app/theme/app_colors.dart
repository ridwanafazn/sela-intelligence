import 'package:flutter/material.dart';

/// Cold Current: a clear, light palette with cobalt as the signal.
///
/// The ground is cool white-blue, text is deep navy, and the accents are
/// electric cobalt, glacier cyan, violet, and mint. Coral is reserved for
/// destructive or urgent states. No warm cream or yellow carries the brand.
abstract final class AppColors {
  static const background = Color(0xFFF2F7FE);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF7FAFF);
  static const surfaceVariant = Color(0xFFE6EEFB);

  static const primary = Color(0xFF2457F5);
  static const primaryDeep = Color(0xFF173BB8);
  static const primaryContainer = Color(0xFFDFE8FF);
  static const onPrimaryContainer = Color(0xFF15317F);

  static const accent = Color(0xFF6D5DF6);
  static const accentSoft = Color(0xFFECE9FF);

  static const sky = Color(0xFF8FD8FF);
  static const skySoft = Color(0xFFE4F5FF);
  static const skyTint = Color(0xFFD6ECFF);
  static const violetTint = Color(0xFFE3DCFF);
  static const mintTint = Color(0xFFD6F8EE);
  static const violet = Color(0xFFB9B1FF);
  static const violetSoft = Color(0xFFEDEAFF);
  static const ice = Color(0xFFC9F1FF);
  static const iceSoft = Color(0xFFE9FAFF);
  static const mint = Color(0xFF7BE3C7);
  static const mintSoft = Color(0xFFE1FBF3);
  static const coral = Color(0xFFF47C8A);
  static const coralSoft = Color(0xFFFFE8EC);

  static const ink = Color(0xFF0E1730);
  static const muted = Color(0xFF5B6780);
  static const outline = Color(0xFFD6E2F3);
  static const outlineSoft = Color(0xFFEAF1FB);

  static const success = Color(0xFF0F7A5A);
  static const warning = Color(0xFFA05A00);
  static const error = Color(0xFFC23B4A);
  static const errorSoft = Color(0xFFFFE5E9);

  static const auroraGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF7FAFF), Color(0xFFEDF4FF), Color(0xFFF4F0FF)],
    stops: [0, 0.56, 1],
  );

  static const skyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDCEBFF), Color(0xFFC9DBFF)],
  );

  static const violetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFECE9FF), Color(0xFFDCE6FF)],
  );

  static const mintGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDDFBF3), Color(0xFFD6EAFF)],
  );

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2E63FF), Color(0xFF1B3FC4)],
  );

  /// The signature "current" thread: cobalt, glacier cyan, violet.
  static const currentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, sky, accent],
  );

  static const currentVerticalGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primary, sky, accent],
  );

  static const cardShadow = [
    BoxShadow(color: Color(0x1412295A), blurRadius: 30, offset: Offset(0, 14)),
  ];

  static const primaryGlow = [
    BoxShadow(color: Color(0x332457F5), blurRadius: 28, offset: Offset(0, 12)),
  ];
}
