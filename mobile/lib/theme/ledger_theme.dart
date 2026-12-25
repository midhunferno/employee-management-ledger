import 'package:flutter/material.dart';

/// Design tokens for the "Five-Year Line" Swiss editorial ledger.
///
/// Strict green rule: rows are filled with `veteranFill` ONLY when the API
/// returns `is_highlighted == true`.
class LedgerColors {
  const LedgerColors._();

  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF111111);
  static const Color mutedYear = Color(0xFF5C5C5C);
  static const Color inactiveInk = Color(0xFF525252);
  static const Color secondaryInk = Color(0xFF4A4A4A);
  static const Color hintInk = Color(0xFF707070);
  static const Color hairline = Color(0xFFE5E5E5);
  static const Color subtleSurface = Color(0xFFF6F6F6);
  static const Color border = Color(0xFFD4D4D4);

  // Reserved for `is_highlighted == true` rows, veteran headline count, and veteran sheet badge/box.
  static const Color veteranFill = Color(0xFF0F7A43);
  static const Color veteranSubtitle = Color(0xFFE7F6ED);
  static const Color veteranDivider = Color(0xFF3B9466);
  static const Color veteranTint = Color(0xFFEBF6F0);

  // Used only for destructive confirmation and form validation errors.
  static const Color destructive = Color(0xFFB42318);
  static const Color destructiveSoftBg = Color(0xFFFAF4F2);
  static const Color destructiveBg = Color(0xFFFDF2F2);
}

class LedgerFonts {
  const LedgerFonts._();

  static const String display = 'Bricolage Grotesque';
  static const String mono = 'IBM Plex Mono';
}

ThemeData buildLedgerTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: LedgerColors.ink,
    onPrimary: LedgerColors.surface,
    secondary: LedgerColors.secondaryInk,
    onSecondary: LedgerColors.surface,
    error: LedgerColors.destructive,
    onError: LedgerColors.surface,
    surface: LedgerColors.surface,
    onSurface: LedgerColors.ink,
    outline: LedgerColors.border,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: LedgerColors.surface,
    fontFamily: LedgerFonts.display,
    dialogTheme: const DialogThemeData(
      backgroundColor: LedgerColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: LedgerColors.ink, width: 1.5),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: LedgerColors.ink,
      contentTextStyle: TextStyle(
        fontFamily: LedgerFonts.mono,
        color: LedgerColors.surface,
        fontSize: 13,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: LedgerColors.surface,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: LedgerColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: LedgerColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: LedgerColors.ink, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: LedgerColors.destructive),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: LedgerColors.destructive, width: 1.5),
      ),
      labelStyle: TextStyle(
        fontFamily: LedgerFonts.mono,
        fontSize: 12.5,
        color: LedgerColors.secondaryInk,
      ),
      hintStyle: TextStyle(
        fontFamily: LedgerFonts.mono,
        fontSize: 13,
        color: LedgerColors.hintInk,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LedgerColors.surface;
        }
        return LedgerColors.secondaryInk;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LedgerColors.ink;
        }
        return LedgerColors.subtleSurface;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LedgerColors.ink;
        }
        return LedgerColors.border;
      }),
    ),
  );
}
