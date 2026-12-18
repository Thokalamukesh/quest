import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Official Wonderla (`wonderla.com`) brand color tokens.
/// Royal Blue `#334DCF`, Deep Navy `#22304A`, Promo Navy `#0C1D3F`,
/// Signature Yellow `#FAD600`, Periwinkle `#788BEB`, Muted Blue-Gray `#717D92`,
/// and crisp `#F5F5F5` / `#FFFFFF` surfaces.
const wonderlaNavy = Color(0xFF22304A);
const wonderlaDeepNavy = Color(0xFF0C1D3F);
const wonderlaCobalt = Color(0xFF334DCF);
const wonderlaBlue = Color(0xFF334DCF);
const wonderlaPeriwinkle = Color(0xFF788BEB);
const wonderlaBlueTint = Color(0xFFEEF1FC);
const wonderlaBlueBorder = Color(0xFFA3ADDD);
const wonderlaGold = Color(0xFFFAD600);
const wonderlaWarmGold = Color(0xFFFFD700);
const wonderlaYellowTint = Color(0xFFFFF8CC);
const wonderlaCream = Color(0xFFF5F5F5);
const wonderlaWhite = Color(0xFFFFFFFF);
const wonderlaSurface = Color(0xFFFFFFFF);
const wonderlaBorder = Color(0xFFE5E5E5);
const wonderlaMuted = Color(0xFF717D92);
const wonderlaSuccess = Color(0xFF16835D);
const wonderlaWarning = Color(0xFFB45309);
const wonderlaFlagRed = Color(0xFFDC2626);

const wonderlaCardRadius = 18.0;

ThemeData? _cachedWonderlaTheme;

/// Official `wonderla.com` display & UI font family (`Mulish`).
String? get wonderlaDisplayFontFamily =>
    _cachedDisplayFontFamily ??= GoogleFonts.mulish().fontFamily;
String? _cachedDisplayFontFamily;

ThemeData buildWonderlaTheme() {
  final existing = _cachedWonderlaTheme;
  if (existing != null) return existing;

  final scheme = ColorScheme.fromSeed(
    seedColor: wonderlaCobalt,
    brightness: Brightness.light,
    primary: wonderlaCobalt,
    onPrimary: wonderlaWhite,
    secondary: wonderlaGold,
    onSecondary: wonderlaCobalt,
    surface: wonderlaSurface,
    onSurface: wonderlaNavy,
    error: wonderlaFlagRed,
    onError: wonderlaWhite,
  );

  final bodyFontFamily = GoogleFonts.mulish().fontFamily;
  final displayFontFamily = wonderlaDisplayFontFamily;

  final textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: displayFontFamily,
      color: wonderlaNavy,
      fontSize: 36,
      fontWeight: FontWeight.w900,
      height: 1.04,
      letterSpacing: -1.2,
    ),
    headlineLarge: TextStyle(
      fontFamily: displayFontFamily,
      color: wonderlaNavy,
      fontSize: 30,
      fontWeight: FontWeight.w900,
      height: 1.08,
      letterSpacing: -0.9,
    ),
    headlineMedium: TextStyle(
      fontFamily: displayFontFamily,
      color: wonderlaNavy,
      fontSize: 24,
      fontWeight: FontWeight.w900,
      height: 1.14,
      letterSpacing: -0.6,
    ),
    titleLarge: TextStyle(
      fontFamily: displayFontFamily,
      color: wonderlaNavy,
      fontSize: 20,
      fontWeight: FontWeight.w800,
      height: 1.22,
      letterSpacing: -0.35,
    ),
    titleMedium: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaNavy,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      height: 1.26,
    ),
    titleSmall: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaNavy,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      height: 1.26,
    ),
    bodyLarge: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaNavy,
      fontSize: 15,
      height: 1.45,
      letterSpacing: 0.0,
    ),
    bodyMedium: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaMuted,
      fontSize: 14,
      height: 1.4,
      letterSpacing: 0.0,
    ),
    bodySmall: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaMuted,
      fontSize: 12,
      height: 1.35,
      letterSpacing: 0.0,
    ),
    labelLarge: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaNavy,
      fontSize: 14,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.1,
    ),
    labelMedium: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaMuted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.0,
    ),
    labelSmall: TextStyle(
      fontFamily: bodyFontFamily,
      color: wonderlaMuted,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    ),
  );

  return _cachedWonderlaTheme = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: wonderlaCream,
    canvasColor: wonderlaCream,
    fontFamily: bodyFontFamily,
    textTheme: textTheme,
    iconTheme: const IconThemeData(color: wonderlaCobalt),
    appBarTheme: AppBarTheme(
      backgroundColor: wonderlaSurface,
      foregroundColor: wonderlaNavy,
      surfaceTintColor: wonderlaSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: displayFontFamily,
        color: wonderlaNavy,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: wonderlaSurface,
      surfaceTintColor: wonderlaSurface,
      elevation: 1,
      shadowColor: wonderlaNavy.withValues(alpha: .08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(wonderlaCardRadius),
        side: const BorderSide(color: wonderlaBorder),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: wonderlaSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: const TextStyle(color: wonderlaMuted),
      labelStyle: const TextStyle(color: wonderlaMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: wonderlaBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: wonderlaBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: wonderlaCobalt, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: wonderlaFlagRed),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: wonderlaCobalt,
        side: const BorderSide(color: wonderlaBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: wonderlaWhite,
      selectedColor: wonderlaCobalt,
      side: const BorderSide(color: wonderlaBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      labelStyle: const TextStyle(color: wonderlaNavy),
    ),
    dividerTheme: const DividerThemeData(color: wonderlaBorder, thickness: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: wonderlaWhite,
      surfaceTintColor: wonderlaWhite,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: wonderlaWhite,
      surfaceTintColor: wonderlaWhite,
      showDragHandle: true,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: wonderlaCobalt,
      linearTrackColor: wonderlaBorder,
    ),
  );
}
