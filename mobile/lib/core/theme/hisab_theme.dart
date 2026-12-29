import 'package:flutter/material.dart';

import 'hisab_colors.dart';
import 'hisab_palette.dart';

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

/// থিম choice saved on the phone (`settings.theme`, ADR-0025) → [ThemeMode]. Unknown values are light.
ThemeMode themeModeOf(String choice) => switch (choice) {
      'system' => ThemeMode.system,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.light,
    };

/// HISAB360's look (redesign, ADR-0012): Noto Sans Bengali (Hind Siliguri fallback),
/// a canvas with card surfaces, one brand green, and flat filled inputs. [brightness] picks
/// [HisabPalette.light] (exactly the old look) or [HisabPalette.dark] (ADR-0025).
ThemeData hisabTheme([Brightness brightness = Brightness.light]) {
  final p = brightness == Brightness.dark ? HisabPalette.dark : HisabPalette.light;
  const radius = BorderRadius.all(Radius.circular(12));
  const font = 'NotoSansBengali';
  const fallback = ['HindSiliguri'];
  final scheme = ColorScheme.fromSeed(seedColor: HisabPalette.light.primary, brightness: brightness).copyWith(
    primary: p.primary,
    onPrimary: p.primaryForeground,
    secondary: p.primary,
    onSecondary: p.primaryForeground,
    surface: p.card,
    onSurface: p.foreground,
    error: p.destructive,
    outline: p.border,
    outlineVariant: p.border,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    extensions: [p],
    fontFamily: font,
    fontFamilyFallback: fallback,
    splashFactory: InkSparkle.splashFactory,
  );
  const buttonText = TextStyle(fontFamily: font, fontFamilyFallback: fallback, fontSize: 17, fontWeight: FontWeight.w700);
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: p.foreground, displayColor: p.foreground).copyWith(
          bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 17, color: p.foreground),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16, color: p.foreground),
        ),
    cardTheme: CardThemeData(
      color: p.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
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
        foregroundColor: p.foreground,
        backgroundColor: p.card,
        side: BorderSide(color: p.border),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: buttonText.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.primary,
        textStyle: buttonText.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceSunk,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: p.inkSubtle, fontWeight: FontWeight.w400),
      border: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
      enabledBorder: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: p.primary, width: 1.5)),
    ),
    dividerTheme: DividerThemeData(color: p.border, space: 1, thickness: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.card, showDragHandle: false),
    popupMenuTheme: PopupMenuThemeData(
      color: p.card,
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
