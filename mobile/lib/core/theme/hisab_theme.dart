import 'package:flutter/material.dart';

import 'hisab_colors.dart';

/// Pocket colour key (from `Pocket.color`) → colour. `mobile` has no CSS colour
/// on the web, so it uses the text colour there too.
Color pocketColor(String key) => switch (key) {
      'cash' => HisabColors.cash,
      'bkash' => HisabColors.bkash,
      'nagad' => HisabColors.nagad,
      'rocket' => HisabColors.rocket,
      'flexi' => HisabColors.flexi,
      'pharma' => HisabColors.pharma,
      _ => HisabColors.foreground,
    };

/// HISAB360's look (redesign, ADR-0012): Noto Sans Bengali (Hind Siliguri fallback),
/// a light canvas with white surfaces, one brand green, and flat filled inputs.
ThemeData hisabTheme() {
  const radius = BorderRadius.all(Radius.circular(12));
  const font = 'NotoSansBengali';
  const fallback = ['HindSiliguri'];
  final scheme = ColorScheme.fromSeed(seedColor: HisabColors.primary).copyWith(
    primary: HisabColors.primary,
    onPrimary: HisabColors.primaryForeground,
    secondary: HisabColors.primary,
    onSecondary: HisabColors.primaryForeground,
    surface: HisabColors.card,
    onSurface: HisabColors.foreground,
    error: HisabColors.destructive,
    outline: HisabColors.border,
    outlineVariant: HisabColors.border,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: HisabColors.background,
    fontFamily: font,
    fontFamilyFallback: fallback,
    splashFactory: InkSparkle.splashFactory,
  );
  const buttonText = TextStyle(fontFamily: font, fontFamilyFallback: fallback, fontSize: 17, fontWeight: FontWeight.w700);
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: HisabColors.foreground, displayColor: HisabColors.foreground).copyWith(
          bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 17, color: HisabColors.foreground),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16, color: HisabColors.foreground),
        ),
    cardTheme: const CardThemeData(
      color: HisabColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 50),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: radius),
        // A button's textStyle replaces the theme font, so name it again.
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 46),
        foregroundColor: HisabColors.foreground,
        backgroundColor: HisabColors.card,
        side: const BorderSide(color: HisabColors.border),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: buttonText.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: HisabColors.primary,
        textStyle: buttonText.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Color(0xFFEDF1EF),
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: Color(0xFF8A968F), fontWeight: FontWeight.w400),
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: HisabColors.primary, width: 1.5)),
    ),
    dividerTheme: const DividerThemeData(color: HisabColors.border, space: 1, thickness: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: HisabColors.card, showDragHandle: false),
    popupMenuTheme: PopupMenuThemeData(
      color: HisabColors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

/// `.money-gave` (src/styles.css): money that came to the shop or that people owe it.
const moneyGave = Color(0xFF006100);

/// `.money-took`: money that left the shop or that the shop owes.
const moneyTook = Color(0xFFC21725);
