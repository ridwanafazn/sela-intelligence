// Design prototype for ADR-0002: cold, compact, one family (Figtree).
import 'package:flutter/material.dart';

/// Cool white, navy ink, one cobalt thread, one ice highlight.
class Tone extends ThemeExtension<Tone> {
  const Tone({
    required this.ground,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.tint,
  });

  final Color ground, surface, ink, muted, line, accent, tint;

  /// `ground` equals Android's launch colour, so the splash has no seam.
  static const day = Tone(
    ground: Color(0xFFF6F7FB),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF151B2E),
    muted: Color(0xFF59627A),
    line: Color(0xFFE3E7F0),
    accent: Color(0xFF2453D6),
    tint: Color(0xFFE2EAFF),
  );

  static const night = Tone(
    ground: Color(0xFF0D121D),
    surface: Color(0xFF151C2B),
    ink: Color(0xFFE6EBF5),
    muted: Color(0xFF98A3B9),
    line: Color(0xFF242E42),
    accent: Color(0xFF82A8FF),
    tint: Color(0xFF1C2C52),
  );

  static Tone of(BuildContext context) => Theme.of(context).extension<Tone>()!;

  /// Nothing in this design is heavier than 600.
  TextStyle text(
    double size, {
    double weight = 400,
    double height = 1.4,
    Color? color,
  }) => TextStyle(
    fontFamily: 'Figtree',
    fontSize: size,
    height: height,
    color: color ?? ink,
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
  );

  BoxDecoration get card => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: line),
  );

  @override
  Tone copyWith() => this;

  @override
  Tone lerp(Tone? other, double t) => t < 0.5 ? this : other ?? this;
}

ThemeData toneTheme(Tone c, Brightness brightness) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: c.accent,
        brightness: brightness,
      ).copyWith(
        primary: c.accent,
        onPrimary: brightness == Brightness.light ? Colors.white : c.ground,
        surface: c.ground,
        onSurface: c.ink,
        onSurfaceVariant: c.muted,
        outline: c.muted,
        outlineVariant: c.line,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  // 36 dp to the eye, 48 dp to the finger.
  const buttonSize = Size(0, 36);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 14);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Figtree',
    extensions: [c],
    scaffoldBackgroundColor: c.ground,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    appBarTheme: AppBarTheme(
      toolbarHeight: 52,
      backgroundColor: c.ground,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      titleTextStyle: c.text(15, weight: 600),
      iconTheme: IconThemeData(color: c.ink, size: 20),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: shape,
        textStyle: c.text(13, weight: 600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: shape,
        foregroundColor: c.ink,
        backgroundColor: c.surface,
        side: BorderSide(color: c.line),
        textStyle: c.text(13, weight: 500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: buttonSize,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: shape,
        textStyle: c.text(13, weight: 600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 60,
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.tint,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => c.text(
          11,
          weight: states.contains(WidgetState.selected) ? 600 : 500,
          color: states.contains(WidgetState.selected) ? c.accent : c.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 21,
          color: states.contains(WidgetState.selected) ? c.accent : c.muted,
        ),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: c.text(13, color: c.ground),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.accent,
      selectionColor: c.accent.withValues(alpha: 0.22),
      selectionHandleColor: c.accent,
    ),
  );
}
