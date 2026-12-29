import 'package:flutter/material.dart';

import '../ui/tokens.dart';

/// HISAB360's colours for one theme (dark mode, ADR-0025). [light] is exactly the colours the app had
/// before dark mode; [dark] mirrors the web's `.dark` tokens in src/styles.css. Read it with `context.hx`.
@immutable
class HisabPalette extends ThemeExtension<HisabPalette> {
  const HisabPalette({
    required this.background,
    required this.foreground,
    required this.card,
    required this.primary,
    required this.primaryForeground,
    required this.secondary,
    required this.mutedForeground,
    required this.accent,
    required this.destructive,
    required this.destructiveForeground,
    required this.border,
    required this.cash,
    required this.bkash,
    required this.nagad,
    required this.rocket,
    required this.flexi,
    required this.pharma,
    required this.phone,
    required this.owed,
    required this.held,
    required this.moneyGave,
    required this.moneyTook,
    required this.brand,
    required this.brandStrong,
    required this.brandSoft,
    required this.onBrand,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.line,
    required this.canvas,
    required this.surface,
    required this.surfaceSunk,
    required this.moneyIn,
    required this.moneyInSoft,
    required this.moneyOut,
    required this.moneyOutSoft,
    required this.lent,
    required this.lentSoft,
    required this.borrowed,
    required this.borrowedSoft,
    required this.warn,
    required this.warnSoft,
    required this.danger,
    required this.scrim,
    required this.onStrong,
    required this.onInk,
    required this.logoChip,
    required this.shadowSoft,
    required this.shadowFaint,
    required this.shadowBrand,
    required this.mobileInk,
    required this.figureEmpty,
    required this.toast,
    required this.toastMuted,
    required this.bannerFill,
    required this.bannerMuted,
    required this.bannerVeil,
    required this.reminder,
    required this.profileInk,
    required this.profileStrong,
    required this.profileMarkBg,
    required this.profileMarkInk,
    required this.profileIcoBg,
    required this.profileEditBg,
    required this.profileEditLine,
  });

  // The web's tokens (were HisabColors).
  /// --background: the page.
  final Color background;
  /// --foreground: body text.
  final Color foreground;
  /// --card: cards, sheets, dialogs.
  final Color card;
  /// --primary: brand green (lighter in dark, so it reads on dark surfaces).
  final Color primary;
  /// --primary-foreground: text on primary.
  final Color primaryForeground;
  /// --secondary.
  final Color secondary;
  /// --muted-foreground: secondary text.
  final Color mutedForeground;
  /// --accent: selected and pressed backgrounds.
  final Color accent;
  /// --destructive.
  final Color destructive;
  /// --destructive-foreground.
  final Color destructiveForeground;
  /// --border.
  final Color border;
  /// --cash.
  final Color cash;
  /// --bkash.
  final Color bkash;
  /// --nagad.
  final Color nagad;
  /// --rocket.
  final Color rocket;
  /// --flexi.
  final Color flexi;
  /// --pharma.
  final Color pharma;
  /// --phone.
  final Color phone;
  /// --owed: money people owe the shop.
  final Color owed;
  /// --held: money the shop holds for people.
  final Color held;
  /// .money-gave: money that came to the shop.
  final Color moneyGave;
  /// .money-took: money that left the shop.
  final Color moneyTook;
  // Redesign tokens (were Hx, ADR-0012).
  /// Brand green.
  final Color brand;
  /// Pressed / deeper brand.
  final Color brandStrong;
  /// Brand tint behind brand text.
  final Color brandSoft;
  /// Text and icons on brand fills.
  final Color onBrand;
  /// Main text.
  final Color ink;
  /// Secondary text.
  final Color inkMuted;
  /// Hints and placeholders.
  final Color inkSubtle;
  /// Hairlines and borders.
  final Color line;
  /// Screen background.
  final Color canvas;
  /// Cards and sheets.
  final Color surface;
  /// Inputs and sunk areas.
  final Color surfaceSunk;
  /// Money in.
  final Color moneyIn;
  /// Money-in tint.
  final Color moneyInSoft;
  /// Money out.
  final Color moneyOut;
  /// Money-out tint.
  final Color moneyOutSoft;
  /// Lent (ধার দিয়েছি).
  final Color lent;
  /// Lent tint.
  final Color lentSoft;
  /// Borrowed (ধার নিয়েছি).
  final Color borrowed;
  /// Borrowed tint.
  final Color borrowedSoft;
  /// Warnings.
  final Color warn;
  /// Warning tint.
  final Color warnSoft;
  /// Errors.
  final Color danger;
  /// Behind sheets and dialogs.
  final Color scrim;
  // New for dark mode.
  /// Text and icons on wallet, money and brand fills (the web's --on-strong).
  final Color onStrong;
  /// Text on surfaces that stay dark in both themes (the web's --on-ink).
  final Color onInk;
  /// Behind wallet logos: none in light, a light chip in dark (the web's --logo-chip).
  final Color logoChip;
  // Widget colours that were fixed literals (Tasks 4-6).
  /// Raised chips and selected pills.
  final Color shadowSoft;
  /// The raised segment in a toggle.
  final Color shadowFaint;
  /// Under the নতুন হিসাব button.
  final Color shadowBrand;
  /// The মোবাইল pocket (no wallet colour on the web).
  final Color mobileInk;
  /// An amount field before anything is typed.
  final Color figureEmpty;
  /// The saved popup: dark in both themes, with onInk text.
  final Color toast;
  /// Second line of the saved popup.
  final Color toastMuted;
  /// The হোম balance card: brand green, a deep green in dark (the web's --banner-ink).
  final Color bannerFill;
  /// The label on the balance card.
  final Color bannerMuted;
  /// The ব্যালেন্স দেখুন pill on the balance card.
  final Color bannerVeil;
  /// The backup reminder card on হোম.
  final Color reminder;
  /// সেটিংস profile card: labels, icons and the রিসেট button.
  final Color profileInk;
  /// Profile card values (phone, PIN).
  final Color profileStrong;
  /// The avatar circle on the profile head (stays light on the dark green head).
  final Color profileMarkBg;
  /// The avatar icon.
  final Color profileMarkInk;
  /// Behind a profile tile icon.
  final Color profileIcoBg;
  /// A tile edit button.
  final Color profileEditBg;
  /// A tile edit button border.
  final Color profileEditLine;

  static const light = HisabPalette(
    background: Color(0xFFF4F6F5),
    foreground: Color(0xFF13201A),
    card: Color(0xFFFFFFFF),
    primary: Color(0xFF005638),
    primaryForeground: Color(0xFFF7FBF8),
    secondary: Color(0xFFFFFFFF),
    mutedForeground: Color(0xFF55655D),
    accent: Color(0xFFEDF1EF),
    destructive: Color(0xFFE7000B),
    destructiveForeground: Color(0xFFF8FAFC),
    border: Color(0xFFE3E8E5),
    cash: Color(0xFF097F23),
    bkash: Color(0xFFC61583),
    nagad: Color(0xFFD06300),
    rocket: Color(0xFF91288C),
    flexi: Color(0xFF5437C0),
    pharma: Color(0xFFCB4A2A),
    phone: Color(0xFF4F46E5),
    owed: Color(0xFFAA6A00),
    held: Color(0xFF256DB9),
    moneyGave: Color(0xFF006100),
    moneyTook: Color(0xFFC21725),
    brand: Color(0xFF005638),
    brandStrong: Color(0xFF00402A),
    brandSoft: Color(0xFFE5F0EA),
    onBrand: Color(0xFFFFFFFF),
    ink: Color(0xFF13201A),
    inkMuted: Color(0xFF55655D),
    inkSubtle: Color(0xFF8A968F),
    line: Color(0xFFE3E8E5),
    canvas: Color(0xFFF4F6F5),
    surface: Color(0xFFFFFFFF),
    surfaceSunk: Color(0xFFEDF1EF),
    moneyIn: Color(0xFF0B7A3B),
    moneyInSoft: Color(0xFFE3F3E8),
    moneyOut: Color(0xFFC0262D),
    moneyOutSoft: Color(0xFFFBE7E7),
    lent: Color(0xFFA85A00),
    lentSoft: Color(0xFFFBEEDB),
    borrowed: Color(0xFF1F5FB8),
    borrowedSoft: Color(0xFFE3ECF9),
    warn: Color(0xFF9A5B00),
    warnSoft: Color(0xFFFDF1DC),
    danger: Color(0xFFC0262D),
    scrim: Color(0x8013201A),
    onStrong: Color(0xFFFFFFFF),
    onInk: Color(0xFFFFFFFF),
    logoChip: Color(0x00000000),
    shadowSoft: Color(0x1A13201A),
    shadowFaint: Color(0x1413201A),
    shadowBrand: Color(0x33005638),
    mobileInk: Color(0xFF3F4A5A),
    figureEmpty: Color(0xFFC3CCC7),
    toast: Color(0xFF13201A),
    toastMuted: Color(0xFFC9D4CE),
    bannerFill: Color(0xFF005638),
    bannerMuted: Color(0xFFCFE3D8),
    bannerVeil: Color(0x26FFFFFF),
    reminder: Color(0xFFFFF4DB),
    profileInk: Color(0xFF005638),
    profileStrong: Color(0xFF14231C),
    profileMarkBg: Color(0xFFC6EAD8),
    profileMarkInk: Color(0xFF0F5A3C),
    profileIcoBg: Color(0xFFB5E2C8),
    profileEditBg: Color(0xB3F1F9F3),
    profileEditLine: Color(0x47577A68),
  );

  static const dark = HisabPalette(
    background: Color(0xFF0B110E),
    foreground: Color(0xFFE1EAE5),
    card: Color(0xFF131C18),
    primary: Color(0xFF64C897),
    primaryForeground: Color(0xFF071A13),
    secondary: Color(0xFF1C2420),
    mutedForeground: Color(0xFFA1AFA6),
    accent: Color(0xFF182E24),
    destructive: Color(0xFFF66D67),
    destructiveForeground: Color(0xFF22100F),
    border: Color(0xFF2C3531),
    cash: Color(0xFF68C36D),
    bkash: Color(0xFFF47DB9),
    nagad: Color(0xFFFB9D59),
    rocket: Color(0xFFD87FD1),
    flexi: Color(0xFF9D98F2),
    pharma: Color(0xFFF89177),
    phone: Color(0xFF8F9BFB),
    owed: Color(0xFFEDB160),
    held: Color(0xFF78AFEF),
    moneyGave: Color(0xFF6ECA73),
    moneyTook: Color(0xFFF97770),
    brand: Color(0xFF64C897),
    brandStrong: Color(0xFF53AD81),
    brandSoft: Color(0xFF163527),
    onBrand: Color(0xFF071A13),
    ink: Color(0xFFE1EAE5),
    inkMuted: Color(0xFFA1AFA6),
    inkSubtle: Color(0xFF79837D),
    line: Color(0xFF2C3531),
    canvas: Color(0xFF0B110E),
    surface: Color(0xFF131C18),
    surfaceSunk: Color(0xFF1C2420),
    moneyIn: Color(0xFF6ECA73),
    moneyInSoft: Color(0xFF18361A),
    moneyOut: Color(0xFFF97770),
    moneyOutSoft: Color(0xFF47211E),
    lent: Color(0xFFEFB062),
    lentSoft: Color(0xFF402C12),
    borrowed: Color(0xFF7AAEEF),
    borrowedSoft: Color(0xFF1C2F46),
    warn: Color(0xFFF2B966),
    warnSoft: Color(0xFF3F2C10),
    danger: Color(0xFFF66D67),
    scrim: Color(0x99000000),
    onStrong: Color(0xFF071A13),
    onInk: Color(0xFFFFFFFF),
    logoChip: Color(0xFFEFF3F1),
    shadowSoft: Color(0x66000000),
    shadowFaint: Color(0x4D000000),
    shadowBrand: Color(0x59000000),
    mobileInk: Color(0xFFB5BFCB),
    figureEmpty: Color(0xFF4F5754),
    toast: Color(0xFF27302C),
    toastMuted: Color(0xFFB6C1BA),
    bannerFill: Color(0xFF053D2A),
    bannerMuted: Color(0xFFB9D6C4),
    bannerVeil: Color(0x26FFFFFF),
    reminder: Color(0xFF3E2D10),
    profileInk: Color(0xFF9BD3B6),
    profileStrong: Color(0xFFE9F1EC),
    profileMarkBg: Color(0xFFC6EAD8),
    profileMarkInk: Color(0xFF0F5A3C),
    profileIcoBg: Color(0xFF234C36),
    profileEditBg: Color(0xB2273129),
    profileEditLine: Color(0x47A8C6B5),
  );

  // The type scale (were Hx's text styles), in this palette's inks.
  TextStyle get display => TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.15, color: ink);
  TextStyle get title => TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25, color: ink);
  TextStyle get heading => TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3, color: ink);
  TextStyle get body => TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.4, color: ink);
  TextStyle get bodyStrong => TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.4, color: ink);
  TextStyle get label => TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.35, color: inkMuted);
  TextStyle get caption => TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.35, color: inkMuted);

  /// Pocket colour key (`Pocket.color`) → colour; `mobile` and unknown keys use the text colour.
  Color pocket(String key) => switch (key) {
        'cash' => cash,
        'bkash' => bkash,
        'nagad' => nagad,
        'rocket' => rocket,
        'flexi' => flexi,
        'pharma' => pharma,
        _ => foreground,
      };

  /// The money colour for a direction.
  Color money(MoneyKind k) => switch (k) {
        MoneyKind.neutral => ink,
        MoneyKind.moneyIn => moneyIn,
        MoneyKind.moneyOut => moneyOut,
        MoneyKind.lent => lent,
        MoneyKind.borrowed => borrowed,
      };

  /// The tint behind a money colour.
  Color moneySoft(MoneyKind k) => switch (k) {
        MoneyKind.neutral => surfaceSunk,
        MoneyKind.moneyIn => moneyInSoft,
        MoneyKind.moneyOut => moneyOutSoft,
        MoneyKind.lent => lentSoft,
        MoneyKind.borrowed => borrowedSoft,
      };

  @override
  HisabPalette copyWith({
    Color? background,
    Color? foreground,
    Color? card,
    Color? primary,
    Color? primaryForeground,
    Color? secondary,
    Color? mutedForeground,
    Color? accent,
    Color? destructive,
    Color? destructiveForeground,
    Color? border,
    Color? cash,
    Color? bkash,
    Color? nagad,
    Color? rocket,
    Color? flexi,
    Color? pharma,
    Color? phone,
    Color? owed,
    Color? held,
    Color? moneyGave,
    Color? moneyTook,
    Color? brand,
    Color? brandStrong,
    Color? brandSoft,
    Color? onBrand,
    Color? ink,
    Color? inkMuted,
    Color? inkSubtle,
    Color? line,
    Color? canvas,
    Color? surface,
    Color? surfaceSunk,
    Color? moneyIn,
    Color? moneyInSoft,
    Color? moneyOut,
    Color? moneyOutSoft,
    Color? lent,
    Color? lentSoft,
    Color? borrowed,
    Color? borrowedSoft,
    Color? warn,
    Color? warnSoft,
    Color? danger,
    Color? scrim,
    Color? onStrong,
    Color? onInk,
    Color? logoChip,
    Color? shadowSoft,
    Color? shadowFaint,
    Color? shadowBrand,
    Color? mobileInk,
    Color? figureEmpty,
    Color? toast,
    Color? toastMuted,
    Color? bannerFill,
    Color? bannerMuted,
    Color? bannerVeil,
    Color? reminder,
    Color? profileInk,
    Color? profileStrong,
    Color? profileMarkBg,
    Color? profileMarkInk,
    Color? profileIcoBg,
    Color? profileEditBg,
    Color? profileEditLine,
  }) =>
      HisabPalette(
        background: background ?? this.background,
        foreground: foreground ?? this.foreground,
        card: card ?? this.card,
        primary: primary ?? this.primary,
        primaryForeground: primaryForeground ?? this.primaryForeground,
        secondary: secondary ?? this.secondary,
        mutedForeground: mutedForeground ?? this.mutedForeground,
        accent: accent ?? this.accent,
        destructive: destructive ?? this.destructive,
        destructiveForeground: destructiveForeground ?? this.destructiveForeground,
        border: border ?? this.border,
        cash: cash ?? this.cash,
        bkash: bkash ?? this.bkash,
        nagad: nagad ?? this.nagad,
        rocket: rocket ?? this.rocket,
        flexi: flexi ?? this.flexi,
        pharma: pharma ?? this.pharma,
        phone: phone ?? this.phone,
        owed: owed ?? this.owed,
        held: held ?? this.held,
        moneyGave: moneyGave ?? this.moneyGave,
        moneyTook: moneyTook ?? this.moneyTook,
        brand: brand ?? this.brand,
        brandStrong: brandStrong ?? this.brandStrong,
        brandSoft: brandSoft ?? this.brandSoft,
        onBrand: onBrand ?? this.onBrand,
        ink: ink ?? this.ink,
        inkMuted: inkMuted ?? this.inkMuted,
        inkSubtle: inkSubtle ?? this.inkSubtle,
        line: line ?? this.line,
        canvas: canvas ?? this.canvas,
        surface: surface ?? this.surface,
        surfaceSunk: surfaceSunk ?? this.surfaceSunk,
        moneyIn: moneyIn ?? this.moneyIn,
        moneyInSoft: moneyInSoft ?? this.moneyInSoft,
        moneyOut: moneyOut ?? this.moneyOut,
        moneyOutSoft: moneyOutSoft ?? this.moneyOutSoft,
        lent: lent ?? this.lent,
        lentSoft: lentSoft ?? this.lentSoft,
        borrowed: borrowed ?? this.borrowed,
        borrowedSoft: borrowedSoft ?? this.borrowedSoft,
        warn: warn ?? this.warn,
        warnSoft: warnSoft ?? this.warnSoft,
        danger: danger ?? this.danger,
        scrim: scrim ?? this.scrim,
        onStrong: onStrong ?? this.onStrong,
        onInk: onInk ?? this.onInk,
        logoChip: logoChip ?? this.logoChip,
        shadowSoft: shadowSoft ?? this.shadowSoft,
        shadowFaint: shadowFaint ?? this.shadowFaint,
        shadowBrand: shadowBrand ?? this.shadowBrand,
        mobileInk: mobileInk ?? this.mobileInk,
        figureEmpty: figureEmpty ?? this.figureEmpty,
        toast: toast ?? this.toast,
        toastMuted: toastMuted ?? this.toastMuted,
        bannerFill: bannerFill ?? this.bannerFill,
        bannerMuted: bannerMuted ?? this.bannerMuted,
        bannerVeil: bannerVeil ?? this.bannerVeil,
        reminder: reminder ?? this.reminder,
        profileInk: profileInk ?? this.profileInk,
        profileStrong: profileStrong ?? this.profileStrong,
        profileMarkBg: profileMarkBg ?? this.profileMarkBg,
        profileMarkInk: profileMarkInk ?? this.profileMarkInk,
        profileIcoBg: profileIcoBg ?? this.profileIcoBg,
        profileEditBg: profileEditBg ?? this.profileEditBg,
        profileEditLine: profileEditLine ?? this.profileEditLine,
      );

  @override
  HisabPalette lerp(covariant HisabPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return HisabPalette(
      background: mix(background, other.background),
      foreground: mix(foreground, other.foreground),
      card: mix(card, other.card),
      primary: mix(primary, other.primary),
      primaryForeground: mix(primaryForeground, other.primaryForeground),
      secondary: mix(secondary, other.secondary),
      mutedForeground: mix(mutedForeground, other.mutedForeground),
      accent: mix(accent, other.accent),
      destructive: mix(destructive, other.destructive),
      destructiveForeground: mix(destructiveForeground, other.destructiveForeground),
      border: mix(border, other.border),
      cash: mix(cash, other.cash),
      bkash: mix(bkash, other.bkash),
      nagad: mix(nagad, other.nagad),
      rocket: mix(rocket, other.rocket),
      flexi: mix(flexi, other.flexi),
      pharma: mix(pharma, other.pharma),
      phone: mix(phone, other.phone),
      owed: mix(owed, other.owed),
      held: mix(held, other.held),
      moneyGave: mix(moneyGave, other.moneyGave),
      moneyTook: mix(moneyTook, other.moneyTook),
      brand: mix(brand, other.brand),
      brandStrong: mix(brandStrong, other.brandStrong),
      brandSoft: mix(brandSoft, other.brandSoft),
      onBrand: mix(onBrand, other.onBrand),
      ink: mix(ink, other.ink),
      inkMuted: mix(inkMuted, other.inkMuted),
      inkSubtle: mix(inkSubtle, other.inkSubtle),
      line: mix(line, other.line),
      canvas: mix(canvas, other.canvas),
      surface: mix(surface, other.surface),
      surfaceSunk: mix(surfaceSunk, other.surfaceSunk),
      moneyIn: mix(moneyIn, other.moneyIn),
      moneyInSoft: mix(moneyInSoft, other.moneyInSoft),
      moneyOut: mix(moneyOut, other.moneyOut),
      moneyOutSoft: mix(moneyOutSoft, other.moneyOutSoft),
      lent: mix(lent, other.lent),
      lentSoft: mix(lentSoft, other.lentSoft),
      borrowed: mix(borrowed, other.borrowed),
      borrowedSoft: mix(borrowedSoft, other.borrowedSoft),
      warn: mix(warn, other.warn),
      warnSoft: mix(warnSoft, other.warnSoft),
      danger: mix(danger, other.danger),
      scrim: mix(scrim, other.scrim),
      onStrong: mix(onStrong, other.onStrong),
      onInk: mix(onInk, other.onInk),
      logoChip: mix(logoChip, other.logoChip),
      shadowSoft: mix(shadowSoft, other.shadowSoft),
      shadowFaint: mix(shadowFaint, other.shadowFaint),
      shadowBrand: mix(shadowBrand, other.shadowBrand),
      mobileInk: mix(mobileInk, other.mobileInk),
      figureEmpty: mix(figureEmpty, other.figureEmpty),
      toast: mix(toast, other.toast),
      toastMuted: mix(toastMuted, other.toastMuted),
      bannerFill: mix(bannerFill, other.bannerFill),
      bannerMuted: mix(bannerMuted, other.bannerMuted),
      bannerVeil: mix(bannerVeil, other.bannerVeil),
      reminder: mix(reminder, other.reminder),
      profileInk: mix(profileInk, other.profileInk),
      profileStrong: mix(profileStrong, other.profileStrong),
      profileMarkBg: mix(profileMarkBg, other.profileMarkBg),
      profileMarkInk: mix(profileMarkInk, other.profileMarkInk),
      profileIcoBg: mix(profileIcoBg, other.profileIcoBg),
      profileEditBg: mix(profileEditBg, other.profileEditBg),
      profileEditLine: mix(profileEditLine, other.profileEditLine),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HisabPalette &&
      other.background == background &&
      other.foreground == foreground &&
      other.card == card &&
      other.primary == primary &&
      other.primaryForeground == primaryForeground &&
      other.secondary == secondary &&
      other.mutedForeground == mutedForeground &&
      other.accent == accent &&
      other.destructive == destructive &&
      other.destructiveForeground == destructiveForeground &&
      other.border == border &&
      other.cash == cash &&
      other.bkash == bkash &&
      other.nagad == nagad &&
      other.rocket == rocket &&
      other.flexi == flexi &&
      other.pharma == pharma &&
      other.phone == phone &&
      other.owed == owed &&
      other.held == held &&
      other.moneyGave == moneyGave &&
      other.moneyTook == moneyTook &&
      other.brand == brand &&
      other.brandStrong == brandStrong &&
      other.brandSoft == brandSoft &&
      other.onBrand == onBrand &&
      other.ink == ink &&
      other.inkMuted == inkMuted &&
      other.inkSubtle == inkSubtle &&
      other.line == line &&
      other.canvas == canvas &&
      other.surface == surface &&
      other.surfaceSunk == surfaceSunk &&
      other.moneyIn == moneyIn &&
      other.moneyInSoft == moneyInSoft &&
      other.moneyOut == moneyOut &&
      other.moneyOutSoft == moneyOutSoft &&
      other.lent == lent &&
      other.lentSoft == lentSoft &&
      other.borrowed == borrowed &&
      other.borrowedSoft == borrowedSoft &&
      other.warn == warn &&
      other.warnSoft == warnSoft &&
      other.danger == danger &&
      other.scrim == scrim &&
      other.onStrong == onStrong &&
      other.onInk == onInk &&
      other.logoChip == logoChip &&
      other.shadowSoft == shadowSoft &&
      other.shadowFaint == shadowFaint &&
      other.shadowBrand == shadowBrand &&
      other.mobileInk == mobileInk &&
      other.figureEmpty == figureEmpty &&
      other.toast == toast &&
      other.toastMuted == toastMuted &&
      other.bannerFill == bannerFill &&
      other.bannerMuted == bannerMuted &&
      other.bannerVeil == bannerVeil &&
      other.reminder == reminder &&
      other.profileInk == profileInk &&
      other.profileStrong == profileStrong &&
      other.profileMarkBg == profileMarkBg &&
      other.profileMarkInk == profileMarkInk &&
      other.profileIcoBg == profileIcoBg &&
      other.profileEditBg == profileEditBg &&
      other.profileEditLine == profileEditLine;

  @override
  int get hashCode => Object.hashAll([background, foreground, card, primary, primaryForeground, secondary, mutedForeground, accent, destructive, destructiveForeground, border, cash, bkash, nagad, rocket, flexi, pharma, phone, owed, held, moneyGave, moneyTook, brand, brandStrong, brandSoft, onBrand, ink, inkMuted, inkSubtle, line, canvas, surface, surfaceSunk, moneyIn, moneyInSoft, moneyOut, moneyOutSoft, lent, lentSoft, borrowed, borrowedSoft, warn, warnSoft, danger, scrim, onStrong, onInk, logoChip, shadowSoft, shadowFaint, shadowBrand, mobileInk, figureEmpty, toast, toastMuted, bannerFill, bannerMuted, bannerVeil, reminder, profileInk, profileStrong, profileMarkBg, profileMarkInk, profileIcoBg, profileEditBg, profileEditLine]);
}

/// `context.hx`: the palette of the theme around [this] (light when none is set, as in bare widget tests).
extension HisabPaletteX on BuildContext {
  HisabPalette get hx => Theme.of(this).extension<HisabPalette>() ?? HisabPalette.light;
}
