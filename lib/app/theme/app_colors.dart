import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const background = Color(0xFFFBF7F1);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFFFF9F3);
  static const surfaceVariant = Color(0xFFF3EBDD);

  static const primary = Color(0xFF2F5D50);
  static const primaryDeep = Color(0xFF23463D);
  static const primaryContainer = Color(0xFFDFEDE5);
  static const onPrimaryContainer = Color(0xFF17382F);

  static const clay = Color(0xFFD98E62);
  static const claySoft = Color(0xFFFBE7D8);
  static const peach = Color(0xFFF2B48C);
  static const lavender = Color(0xFFC9C4F2);
  static const lavenderSoft = Color(0xFFEFECFB);
  static const rose = Color(0xFFF4D6D1);

  static const ink = Color(0xFF221F1C);
  static const muted = Color(0xFF6F6A62);
  static const outline = Color(0xFFEADFD1);
  static const outlineSoft = Color(0xFFF2EBE0);

  static const success = Color(0xFF3F6B4F);
  static const warning = Color(0xFFA56A1E);
  static const error = Color(0xFFA33A2B);
  static const errorSoft = Color(0xFFF6DAD4);

  static const dawnGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF6EC), Color(0xFFF8F2E9), Color(0xFFF1ECFA)],
  );

  static const peachGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF9D9C3), Color(0xFFF2B48C)],
  );

  static const mintGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDFEDE5), Color(0xFFBFD9CC)],
  );

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDeep],
  );

  static const cardShadow = [
    BoxShadow(color: Color(0x14221F1C), blurRadius: 28, offset: Offset(0, 12)),
  ];
}
