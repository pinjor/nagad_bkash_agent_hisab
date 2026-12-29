import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/theme/hisab_palette.dart';
import 'package:hisab360/core/theme/hisab_theme.dart';
import 'package:hisab360/core/ui/tokens.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

typedef Pick = Color Function(HisabPalette p);

void main() {
  // Dark mode (ADR-0025): light must look exactly as before, so every light entry is the old constant.
  test('HisabPalette.light equals the colours HISAB360 had before dark mode', () {
    const p = HisabPalette.light;
    final want = <String, (Color, int)>{
      'background': (p.background, 0xFFF4F6F5),
      'foreground': (p.foreground, 0xFF13201A),
      'card': (p.card, 0xFFFFFFFF),
      'primary': (p.primary, 0xFF005638),
      'primaryForeground': (p.primaryForeground, 0xFFF7FBF8),
      'secondary': (p.secondary, 0xFFFFFFFF),
      'mutedForeground': (p.mutedForeground, 0xFF55655D),
      'accent': (p.accent, 0xFFEDF1EF),
      'destructive': (p.destructive, 0xFFE7000B),
      'destructiveForeground': (p.destructiveForeground, 0xFFF8FAFC),
      'border': (p.border, 0xFFE3E8E5),
      'cash': (p.cash, 0xFF097F23),
      'bkash': (p.bkash, 0xFFC61583),
      'nagad': (p.nagad, 0xFFD06300),
      'rocket': (p.rocket, 0xFF91288C),
      'flexi': (p.flexi, 0xFF5437C0),
      'pharma': (p.pharma, 0xFFCB4A2A),
      'phone': (p.phone, 0xFF4F46E5),
      'owed': (p.owed, 0xFFAA6A00),
      'held': (p.held, 0xFF256DB9),
      'moneyGave': (p.moneyGave, 0xFF006100),
      'moneyTook': (p.moneyTook, 0xFFC21725),
      'brand': (p.brand, 0xFF005638),
      'brandStrong': (p.brandStrong, 0xFF00402A),
      'brandSoft': (p.brandSoft, 0xFFE5F0EA),
      'onBrand': (p.onBrand, 0xFFFFFFFF),
      'ink': (p.ink, 0xFF13201A),
      'inkMuted': (p.inkMuted, 0xFF55655D),
      'inkSubtle': (p.inkSubtle, 0xFF8A968F),
      'line': (p.line, 0xFFE3E8E5),
      'canvas': (p.canvas, 0xFFF4F6F5),
      'surface': (p.surface, 0xFFFFFFFF),
      'surfaceSunk': (p.surfaceSunk, 0xFFEDF1EF),
      'moneyIn': (p.moneyIn, 0xFF0B7A3B),
      'moneyInSoft': (p.moneyInSoft, 0xFFE3F3E8),
      'moneyOut': (p.moneyOut, 0xFFC0262D),
      'moneyOutSoft': (p.moneyOutSoft, 0xFFFBE7E7),
      'lent': (p.lent, 0xFFA85A00),
      'lentSoft': (p.lentSoft, 0xFFFBEEDB),
      'borrowed': (p.borrowed, 0xFF1F5FB8),
      'borrowedSoft': (p.borrowedSoft, 0xFFE3ECF9),
      'warn': (p.warn, 0xFF9A5B00),
      'warnSoft': (p.warnSoft, 0xFFFDF1DC),
      'danger': (p.danger, 0xFFC0262D),
      'scrim': (p.scrim, 0x8013201A),
      'onStrong': (p.onStrong, 0xFFFFFFFF),
      'onInk': (p.onInk, 0xFFFFFFFF),
      'logoChip': (p.logoChip, 0x00000000),
      'shadowSoft': (p.shadowSoft, 0x1A13201A),
      'shadowFaint': (p.shadowFaint, 0x1413201A),
      'shadowBrand': (p.shadowBrand, 0x33005638),
      'mobileInk': (p.mobileInk, 0xFF3F4A5A),
      'figureEmpty': (p.figureEmpty, 0xFFC3CCC7),
      'toast': (p.toast, 0xFF13201A),
      'toastMuted': (p.toastMuted, 0xFFC9D4CE),
      'bannerFill': (p.bannerFill, 0xFF005638),
      'bannerMuted': (p.bannerMuted, 0xFFCFE3D8),
      'bannerVeil': (p.bannerVeil, 0x26FFFFFF),
      'reminder': (p.reminder, 0xFFFFF4DB),
      'profileInk': (p.profileInk, 0xFF005638),
      'profileStrong': (p.profileStrong, 0xFF14231C),
      'profileMarkBg': (p.profileMarkBg, 0xFFC6EAD8),
      'profileMarkInk': (p.profileMarkInk, 0xFF0F5A3C),
      'profileIcoBg': (p.profileIcoBg, 0xFFB5E2C8),
      'profileEditBg': (p.profileEditBg, 0xB3F1F9F3),
      'profileEditLine': (p.profileEditLine, 0x47577A68),
    };
    for (final MapEntry(key: name, value: (got, hex)) in want.entries) {
      expect(got.toARGB32(), hex, reason: name);
    }
    expect(p.display, const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.15, color: Color(0xFF13201A)));
    expect(p.label, const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.35, color: Color(0xFF55655D)));
    expect(p.caption.color, const Color(0xFF55655D));
  });

  // The same pairs as the web's theme-contrast.test.ts.
  final body = <String, (Pick, Pick)>{
    'foreground on background': ((p) => p.foreground, (p) => p.background),
    'foreground on card': ((p) => p.foreground, (p) => p.card),
    'mutedForeground on card': ((p) => p.mutedForeground, (p) => p.card),
    'primary on card': ((p) => p.primary, (p) => p.card),
    'primaryForeground on primary': ((p) => p.primaryForeground, (p) => p.primary),
    'onStrong on primary': ((p) => p.onStrong, (p) => p.primary),
    'onBrand on brand': ((p) => p.onBrand, (p) => p.brand),
    'destructive on card': ((p) => p.destructive, (p) => p.card),
    'ink on canvas': ((p) => p.ink, (p) => p.canvas),
    'inkMuted on surface': ((p) => p.inkMuted, (p) => p.surface),
    'inkMuted on surfaceSunk': ((p) => p.inkMuted, (p) => p.surfaceSunk),
    'moneyIn on surface': ((p) => p.moneyIn, (p) => p.surface),
    'moneyOut on surface': ((p) => p.moneyOut, (p) => p.surface),
    'lent on surface': ((p) => p.lent, (p) => p.surface),
    'borrowed on surface': ((p) => p.borrowed, (p) => p.surface),
    'warn on warnSoft': ((p) => p.warn, (p) => p.warnSoft),
    'danger on surface': ((p) => p.danger, (p) => p.surface),
    'onInk on toast': ((p) => p.onInk, (p) => p.toast),
    'toastMuted on toast': ((p) => p.toastMuted, (p) => p.toast),
    'onInk on bannerFill': ((p) => p.onInk, (p) => p.bannerFill),
    'bannerMuted on bannerFill': ((p) => p.bannerMuted, (p) => p.bannerFill),
    'foreground on reminder': ((p) => p.foreground, (p) => p.reminder),
    'profileInk on brandSoft': ((p) => p.profileInk, (p) => p.brandSoft),
    'profileStrong on brandSoft': ((p) => p.profileStrong, (p) => p.brandSoft),
    'profileStrong on surfaceSunk': ((p) => p.profileStrong, (p) => p.surfaceSunk),
    'primaryForeground on profileInk': ((p) => p.primaryForeground, (p) => p.profileInk),
  };
  final large = <String, (Pick, Pick)>{
    for (final MapEntry(key: name, value: wallet) in <String, Pick>{
      'cash': (p) => p.cash,
      'bkash': (p) => p.bkash,
      'nagad': (p) => p.nagad,
      'rocket': (p) => p.rocket,
      'flexi': (p) => p.flexi,
      'pharma': (p) => p.pharma,
      'phone': (p) => p.phone,
    }.entries) ...{
      '$name on card': (wallet, (p) => p.card),
      'onStrong on $name': ((p) => p.onStrong, wallet),
    },
    'moneyTook on card': ((p) => p.moneyTook, (p) => p.card),
    'onStrong on moneyTook': ((p) => p.onStrong, (p) => p.moneyTook),
    'moneyGave on card': ((p) => p.moneyGave, (p) => p.card),
    'owed on card': ((p) => p.owed, (p) => p.card),
    'held on card': ((p) => p.held, (p) => p.card),
    'moneyIn on moneyInSoft': ((p) => p.moneyIn, (p) => p.moneyInSoft),
    'moneyOut on moneyOutSoft': ((p) => p.moneyOut, (p) => p.moneyOutSoft),
    'lent on lentSoft': ((p) => p.lent, (p) => p.lentSoft),
    'borrowed on borrowedSoft': ((p) => p.borrowed, (p) => p.borrowedSoft),
    'brand on brandSoft': ((p) => p.brand, (p) => p.brandSoft),
    'inkSubtle on surface': ((p) => p.inkSubtle, (p) => p.surface),
    'mobileInk on card': ((p) => p.mobileInk, (p) => p.card),
    'profileInk on profileIcoBg': ((p) => p.profileInk, (p) => p.profileIcoBg),
    'profileMarkInk on profileMarkBg': ((p) => p.profileMarkInk, (p) => p.profileMarkBg),
    'onStrong on moneyIn': ((p) => p.onStrong, (p) => p.moneyIn),
  };
  for (final (label, palette) in [('light', HisabPalette.light), ('dark', HisabPalette.dark)]) {
    group('$label palette', () {
      for (final MapEntry(key: name, value: (fg, bg)) in body.entries) {
        test('$name is at least 4.5:1', () => expect(contrast(fg(palette), bg(palette)), greaterThanOrEqualTo(4.5)));
      }
      for (final MapEntry(key: name, value: (fg, bg)) in large.entries) {
        test('$name is at least 3:1', () => expect(contrast(fg(palette), bg(palette)), greaterThanOrEqualTo(3)));
      }
    });
  }

  test('dark differs from light where it must: surfaces dark, text light, logos on a light chip', () {
    const d = HisabPalette.dark;
    expect(d.background.computeLuminance(), lessThan(.05));
    expect(d.card.computeLuminance(), lessThan(.06));
    expect(d.foreground.computeLuminance(), greaterThan(.7));
    expect(d.logoChip.computeLuminance(), greaterThan(.8));
    expect(d.onInk, HisabPalette.light.onInk);
  });

  test('pocket, money and moneySoft pick from the palette', () {
    const d = HisabPalette.dark;
    expect(d.pocket('bkash'), d.bkash);
    expect(d.pocket('mobile'), d.foreground);
    expect(d.money(MoneyKind.lent), d.lent);
    expect(d.money(MoneyKind.neutral), d.ink);
    expect(d.moneySoft(MoneyKind.moneyOut), d.moneyOutSoft);
    expect(HisabPalette.light.pocket('cash').toARGB32(), 0xFF097F23);
    expect(HisabPalette.light.money(MoneyKind.borrowed).toARGB32(), 0xFF1F5FB8);
  });

  test('lerp goes from one palette to the other', () {
    final mid = HisabPalette.light.lerp(HisabPalette.dark, 1);
    expect(mid.background, HisabPalette.dark.background);
    expect(HisabPalette.light.lerp(HisabPalette.dark, 0).card, HisabPalette.light.card);
  });

  test('no file in lib/ outside core/theme/ names a fixed colour (ADR-0025)', () {
    final fixed = RegExp(r'HisabColors\.(?!radius\b)\w+|Hx\.(brand|brandStrong|brandSoft|onBrand|ink|inkMuted|inkSubtle|line|canvas|'
        r'surface|surfaceSunk|moneyIn|moneyInSoft|moneyOut|moneyOutSoft|lent|lentSoft|borrowed|borrowedSoft|warn|warnSoft|danger|'
        r'scrim|display|title|heading|body|bodyStrong|label|caption)\b|Color\(0x|Colors\.(white|black)\b');
    final hits = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.contains('lib/core/theme/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (fixed.hasMatch(lines[i])) hits.add('$path:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(hits, isEmpty);
  });

  test('themeModeOf: সিস্টেম, ডার্ক, and light for anything else', () {
    expect(themeModeOf('system'), ThemeMode.system);
    expect(themeModeOf('dark'), ThemeMode.dark);
    expect(themeModeOf('light'), ThemeMode.light);
    expect(themeModeOf(''), ThemeMode.light);
  });

  test('hisabTheme carries the palette for its brightness; light keeps the old look', () {
    final light = hisabTheme();
    final dark = hisabTheme(Brightness.dark);
    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(light.extension<HisabPalette>(), HisabPalette.light);
    expect(dark.extension<HisabPalette>(), HisabPalette.dark);
    expect(light.scaffoldBackgroundColor.toARGB32(), 0xFFF4F6F5);
    expect(light.colorScheme.primary.toARGB32(), 0xFF005638);
    expect(light.colorScheme.surface.toARGB32(), 0xFFFFFFFF);
    expect(light.inputDecorationTheme.fillColor?.toARGB32(), 0xFFEDF1EF);
    expect(dark.scaffoldBackgroundColor, HisabPalette.dark.background);
    expect(dark.colorScheme.surface, HisabPalette.dark.card);
    expect(dark.colorScheme.onSurface, HisabPalette.dark.foreground);
  });

  testWidgets('context.hx reads the palette of the current theme', (tester) async {
    late HisabPalette seen;
    await tester.pumpWidget(MaterialApp(
      theme: hisabTheme(),
      darkTheme: hisabTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
      home: Builder(builder: (context) {
        seen = context.hx;
        return const SizedBox();
      }),
    ));
    expect(seen, HisabPalette.dark);
  });
}
