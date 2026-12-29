import 'package:flutter/material.dart';

/// HISAB360 spacing and radii (redesign, ADR-0012). Colours and text styles live in the theme
/// palette, `context.hx` (HisabPalette, dark mode ADR-0025).
abstract final class Hx {
  // Spacing (4-pt)
  static const s1 = 4.0, s2 = 8.0, s3 = 12.0, s4 = 16.0, s5 = 20.0, s6 = 24.0, s8 = 32.0;

  // Radii
  static const rControl = 10.0, rSurface = 16.0;
  static const controlRadius = BorderRadius.all(Radius.circular(rControl));
  static const surfaceRadius = BorderRadius.all(Radius.circular(rSurface));
}

/// The money colour for a direction: `in` (came to the shop), `out`, `lent`, `borrowed`.
/// The colours are `context.hx.money(kind)` and `context.hx.moneySoft(kind)`.
enum MoneyKind { neutral, moneyIn, moneyOut, lent, borrowed }
