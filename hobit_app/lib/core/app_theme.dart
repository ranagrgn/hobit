import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Bundled with the app, see pubspec.yaml.
const _font = 'Inter';

/// [compact] gives lower fields and buttons for a phone on its side.
ThemeData buildAppTheme({bool compact = false, bool dark = false}) {
  final colors = dark ? HobitColors.dark : HobitColors.light;
  var scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: colors.primary,
    onPrimary: colors.onPrimary,
    secondary: colors.secondary,
    surface: colors.background,
    error: colors.error,
  );

  if (dark) {
    // Dialogs: the greens of the cards instead of Material's grey.
    scheme = scheme.copyWith(
      surfaceContainerHigh: colors.card,
      surfaceContainerHighest: colors.secondary,
    );
  }

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.background,
  );

  final textTheme = base.textTheme.apply(
    fontFamily: _font,
    bodyColor: colors.textPrimary,
    displayColor: colors.textPrimary,
  );

  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );

  return base.copyWith(
    textTheme: textTheme,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      isDense: compact,
      fillColor: colors.card,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 12 : 16),
      hintStyle: TextStyle(color: colors.textSecondary, fontSize: 14),
      border: border(colors.border),
      enabledBorder: border(colors.border),
      focusedBorder: border(colors.primary, 1.5),
      errorBorder: border(colors.error),
      focusedErrorBorder: border(colors.error, 1.5),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        disabledBackgroundColor: colors.primary.withValues(alpha: 0.45),
        disabledForegroundColor: colors.onPrimary,
        minimumSize: Size.fromHeight(compact ? 46 : 52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: TextStyle(
          fontFamily: _font,
          fontSize: compact ? 14 : 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.primary,
        backgroundColor: colors.card,
        minimumSize: Size.fromHeight(compact ? 46 : 52),
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: TextStyle(
          fontFamily: _font,
          fontSize: compact ? 14 : 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? colors.primary : colors.border,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? colors.border : colors.textPrimary,
      contentTextStyle: dark ? textTheme.bodyMedium?.copyWith(color: colors.textPrimary) : null,
    ),
  );
}
