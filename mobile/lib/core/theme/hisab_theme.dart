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

/// The web's look: Noto Sans Bengali (Hind Siliguri fallback), 18px body, green primary.
ThemeData hisabTheme() {
  const radius = BorderRadius.all(Radius.circular(HisabColors.radius));
  final scheme = ColorScheme.fromSeed(seedColor: HisabColors.primary).copyWith(
    primary: HisabColors.primary,
    onPrimary: HisabColors.primaryForeground,
    secondary: HisabColors.secondary,
    onSecondary: HisabColors.secondaryForeground,
    surface: HisabColors.card,
    onSurface: HisabColors.foreground,
    error: HisabColors.destructive,
    outline: HisabColors.border,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: HisabColors.background,
    fontFamily: 'NotoSansBengali',
    fontFamilyFallback: const ['HindSiliguri'],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: HisabColors.foreground, displayColor: HisabColors.foreground).copyWith(
          bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 18, color: HisabColors.foreground),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16, color: HisabColors.foreground),
        ),
    cardTheme: const CardThemeData(
      color: HisabColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: HisabColors.border)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: HisabColors.foreground,
        side: const BorderSide(color: HisabColors.border),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: HisabColors.card,
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: HisabColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: HisabColors.border)),
    ),
    dividerTheme: const DividerThemeData(color: HisabColors.border, space: 1),
  );
}
