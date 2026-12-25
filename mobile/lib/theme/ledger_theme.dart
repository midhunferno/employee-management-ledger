import 'package:flutter/material.dart';

/// Design tokens for the "Tenure Ledger" aesthetic.
///
/// Strict rule: green tokens (`veteran*`) are reserved ONLY for highlighted
/// employee cards (`isHighlighted == true`). All chrome, KPIs, chips, buttons,
/// and status labels stay in neutral warm paper / deep ink tones.
class LedgerColors {
  const LedgerColors._();

  static const Color background = Color(0xFFF6F3EC);
  static const Color ink = Color(0xFF14213D);
  static const Color headerNavy = Color(0xFF101D35);
  static const Color headerDivider = Color(0xFF253450);
  static const Color headerMutedText = Color(0xFFC2CCE0);
  static const Color headerRingTrack = Color(0xFF2B3B59);
  static const Color headerRingAccent = Color(0xFF4BE089);
  static const Color secondaryInk = Color(0xFF525C70);

  static const Color cardSurface = Color(0xFFFCFBF8);
  static const Color cardBorder = Color(0xFFE4DDD0);
  static const Color divider = Color(0xFFEAE4D8);

  static const Color inactiveSurface = Color(0xFFFAF7F1);
  static const Color inactiveBorder = Color(0xFFE2DCD0);
  static const Color inactiveInk = Color(0xFF3E4759);
  static const Color inactiveAvatarBg = Color(0xFFDAD5CA);
  static const Color inactiveFill = Color(0xFF4D5D79);

  static const Color slateAccent = Color(0xFF4D5D79);
  static const Color ringTrackNeutral = Color(0xFFDCD8CE);
  static const Color activePillBg = Color(0xFFEFECE4);
  static const Color inactivePillBg = Color(0xFFEDE8DE);
  static const Color neutralTrack = Color(0xFFE5E0D5);
  static const Color neutralMarker = Color(0xFF14213D);

  // Reserved EXCLUSIVELY for highlighted (active, > 5 years) employee cards.
  static const Color veteranSurface = Color(0xFFE7F6EB);
  static const Color veteranAccent = Color(0xFF1B7F4B);
  static const Color veteranDarkInk = Color(0xFF14643B);
  static const Color veteranTrack = Color(0xFFC4E2CC);
  static const Color veteranDivider = Color(0xFFC5DFCA);

  // Used only for destructive confirmation and form validation errors.
  static const Color destructive = Color(0xFFB42318);
  static const Color destructiveSoftBg = Color(0xFFFAF4F2);
  static const Color destructiveBg = Color(0xFFFDF2F2);
}

class LedgerFonts {
  const LedgerFonts._();

  static const String heading = 'Space Grotesk';
  static const String body = 'Inter';
}

ThemeData buildLedgerTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: LedgerColors.ink,
    onPrimary: LedgerColors.background,
    secondary: LedgerColors.secondaryInk,
    onSecondary: LedgerColors.cardSurface,
    error: LedgerColors.destructive,
    onError: LedgerColors.cardSurface,
    surface: LedgerColors.cardSurface,
    onSurface: LedgerColors.ink,
    outline: LedgerColors.cardBorder,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: LedgerColors.background,
    fontFamily: LedgerFonts.body,
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontFamily: LedgerFonts.heading,
        fontWeight: FontWeight.w700,
        color: LedgerColors.ink,
        letterSpacing: -0.6,
      ),
      headlineMedium: TextStyle(
        fontFamily: LedgerFonts.heading,
        fontWeight: FontWeight.w700,
        color: LedgerColors.ink,
        letterSpacing: -0.4,
      ),
      titleLarge: TextStyle(
        fontFamily: LedgerFonts.heading,
        fontWeight: FontWeight.w600,
        color: LedgerColors.ink,
      ),
      titleMedium: TextStyle(
        fontFamily: LedgerFonts.body,
        fontWeight: FontWeight.w600,
        color: LedgerColors.ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: LedgerFonts.body,
        color: LedgerColors.ink,
      ),
      bodySmall: TextStyle(
        fontFamily: LedgerFonts.body,
        color: LedgerColors.secondaryInk,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: LedgerColors.cardSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: LedgerColors.cardBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: LedgerColors.ink,
      contentTextStyle: const TextStyle(
        fontFamily: LedgerFonts.body,
        color: LedgerColors.background,
        fontSize: 14,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LedgerColors.cardSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: LedgerColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: LedgerColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: LedgerColors.ink, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: LedgerColors.destructive),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: LedgerColors.destructive, width: 1.5),
      ),
      labelStyle: const TextStyle(
        fontFamily: LedgerFonts.body,
        color: LedgerColors.secondaryInk,
      ),
      hintStyle: const TextStyle(
        fontFamily: LedgerFonts.body,
        color: LedgerColors.secondaryInk,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LedgerColors.background;
        }
        return LedgerColors.secondaryInk;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LedgerColors.ink;
        }
        return LedgerColors.activePillBg;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LedgerColors.ink;
        }
        return LedgerColors.cardBorder;
      }),
    ),
  );
}
