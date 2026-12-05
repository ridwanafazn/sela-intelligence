import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          primaryContainer: AppColors.primaryContainer,
          onPrimaryContainer: AppColors.onPrimaryContainer,
          secondary: AppColors.accent,
          onSecondary: Colors.white,
          secondaryContainer: AppColors.accentSoft,
          onSecondaryContainer: AppColors.ink,
          tertiary: AppColors.sky,
          onTertiary: AppColors.ink,
          tertiaryContainer: AppColors.skySoft,
          onTertiaryContainer: AppColors.ink,
          surface: AppColors.surface,
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.muted,
          surfaceContainerHighest: AppColors.surfaceVariant,
          outline: AppColors.outline,
          outlineVariant: AppColors.outlineSoft,
          error: AppColors.error,
          onError: Colors.white,
          errorContainer: AppColors.errorSoft,
          onErrorContainer: AppColors.error,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Figtree',
    );

    const button = StadiumBorder();
    const buttonText = TextStyle(
      fontFamily: 'Figtree',
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      textTheme: _textTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        toolbarHeight: 54,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Figtree',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: const TextStyle(
          fontFamily: 'Figtree',
          color: AppColors.muted,
          fontSize: 14,
        ),
        hintStyle: const TextStyle(
          fontFamily: 'Figtree',
          color: AppColors.muted,
          fontSize: 14,
        ),
        helperStyle: const TextStyle(
          fontFamily: 'Figtree',
          color: AppColors.muted,
          fontSize: 12,
        ),
        border: _inputBorder(AppColors.outlineSoft),
        enabledBorder: _inputBorder(AppColors.outlineSoft),
        focusedBorder: _inputBorder(AppColors.primary, width: 2),
        errorBorder: _inputBorder(AppColors.error),
        focusedErrorBorder: _inputBorder(AppColors.error, width: 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 44),
          padding: buttonPadding,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: buttonText,
          shape: button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 44),
          padding: buttonPadding,
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          side: BorderSide.none,
          elevation: 3,
          shadowColor: AppShadows.color,
          textStyle: buttonText,
          shape: button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: buttonText,
          shape: button,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        extendedTextStyle: buttonText,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: AppColors.surface,
        // The app draws its own floating bar; this covers platform fallbacks.
        indicatorColor: AppColors.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Figtree',
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.muted,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          fontFamily: 'Figtree',
          fontSize: 13,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.surface,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surface,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: AppShadows.color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shadowColor: AppShadows.color,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      // Material draws an off switch in the outline colour, which is too pale
      // here to read as something that can be switched.
      switchTheme: SwitchThemeData(
        thumbColor: _whenOff(AppColors.muted),
        trackColor: _whenOff(AppColors.surface),
        trackOutlineColor: _whenOff(AppColors.muted),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outlineSoft,
        thickness: 1,
        space: 1,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.deep,
        showCheckmark: false,
        side: const BorderSide(color: AppColors.outlineSoft),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: 'Figtree',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.ink,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 20),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.primary),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primary,
        selectionColor: AppColors.primary.withValues(alpha: 0.18),
        selectionHandleColor: AppColors.primary,
      ),
      splashColor: AppColors.primary.withValues(alpha: 0.08),
      highlightColor: AppColors.primary.withValues(alpha: 0.05),
    );
  }

  /// [color] for an enabled, unselected control; Material's own otherwise.
  static WidgetStateProperty<Color?> _whenOff(Color color) =>
      WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ||
                states.contains(WidgetState.disabled)
            ? null
            : color,
      );

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    TextStyle style(
      double size,
      double height,
      FontWeight weight, {
      double spacing = 0,
      Color color = AppColors.ink,
    }) => TextStyle(
      fontFamily: 'Figtree',
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: spacing,
      color: color,
    );

    return base.copyWith(
      displaySmall: style(30, 1.14, FontWeight.w700, spacing: -0.5),
      headlineMedium: style(27, 1.14, FontWeight.w700, spacing: -0.4),
      headlineSmall: style(20, 1.2, FontWeight.w700, spacing: -0.2),
      titleLarge: style(17, 1.3, FontWeight.w700, spacing: -0.1),
      titleMedium: style(15, 1.35, FontWeight.w700),
      titleSmall: style(14, 1.35, FontWeight.w700),
      bodyLarge: style(15, 1.55, FontWeight.w400),
      bodyMedium: style(14, 1.5, FontWeight.w400),
      bodySmall: style(13, 1.45, FontWeight.w400, color: AppColors.muted),
      labelLarge: style(13, 1.3, FontWeight.w600),
      labelSmall: style(12, 1.3, FontWeight.w500, color: AppColors.muted),
    );
  }
}
