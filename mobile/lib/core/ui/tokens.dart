import 'package:flutter/material.dart';

/// HISAB360 design tokens (redesign, ADR-0012). One brand green, neutral inks, and
/// fixed money colours used the same way on every screen.
abstract final class Hx {
  // Brand
  static const brand = Color(0xFF005638);
  static const brandStrong = Color(0xFF00402A);
  static const brandSoft = Color(0xFFE5F0EA);
  static const onBrand = Color(0xFFFFFFFF);

  // Neutrals
  static const ink = Color(0xFF13201A);
  static const inkMuted = Color(0xFF55655D);
  static const inkSubtle = Color(0xFF8A968F);
  static const line = Color(0xFFE3E8E5);
  static const canvas = Color(0xFFF4F6F5);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSunk = Color(0xFFEDF1EF);

  // Money semantics
  static const moneyIn = Color(0xFF0B7A3B);
  static const moneyInSoft = Color(0xFFE3F3E8);
  static const moneyOut = Color(0xFFC0262D);
  static const moneyOutSoft = Color(0xFFFBE7E7);
  static const lent = Color(0xFFA85A00);
  static const lentSoft = Color(0xFFFBEEDB);
  static const borrowed = Color(0xFF1F5FB8);
  static const borrowedSoft = Color(0xFFE3ECF9);

  // Status
  static const warn = Color(0xFF9A5B00);
  static const warnSoft = Color(0xFFFDF1DC);
  static const danger = Color(0xFFC0262D);
  static const scrim = Color(0x8013201A);

  // Spacing (4-pt)
  static const s1 = 4.0, s2 = 8.0, s3 = 12.0, s4 = 16.0, s5 = 20.0, s6 = 24.0, s8 = 32.0;

  // Radii
  static const rControl = 10.0, rSurface = 16.0;
  static const controlRadius = BorderRadius.all(Radius.circular(rControl));
  static const surfaceRadius = BorderRadius.all(Radius.circular(rSurface));

  // Type scale
  static const display = TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.15, color: ink);
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25, color: ink);
  static const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3, color: ink);
  static const body = TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.4, color: ink);
  static const bodyStrong = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.4, color: ink);
  static const label = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.35, color: inkMuted);
  static const caption = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.35, color: inkMuted);
}

/// The money colour for a direction: `in` (came to the shop), `out`, `lent`, `borrowed`.
enum MoneyKind { neutral, moneyIn, moneyOut, lent, borrowed }

Color moneyColor(MoneyKind k) => switch (k) {
      MoneyKind.neutral => Hx.ink,
      MoneyKind.moneyIn => Hx.moneyIn,
      MoneyKind.moneyOut => Hx.moneyOut,
      MoneyKind.lent => Hx.lent,
      MoneyKind.borrowed => Hx.borrowed,
    };

Color moneySoft(MoneyKind k) => switch (k) {
      MoneyKind.neutral => Hx.surfaceSunk,
      MoneyKind.moneyIn => Hx.moneyInSoft,
      MoneyKind.moneyOut => Hx.moneyOutSoft,
      MoneyKind.lent => Hx.lentSoft,
      MoneyKind.borrowed => Hx.borrowedSoft,
    };
