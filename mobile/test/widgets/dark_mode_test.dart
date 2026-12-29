import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/app.dart';
import 'package:hisab360/core/providers.dart';
import 'package:hisab360/core/theme/hisab_palette.dart';
import 'package:hisab360/core/theme/hisab_theme.dart';
import 'package:hisab360/features/auth/login_screen.dart';

import '../support/app_harness.dart';
import '../support/screen_harness.dart';
import 'login_screen_test.dart' show OnlineOnly;

const dark = HisabPalette.dark;

Color? textColour(WidgetTester t, Finder f) => t.widget<Text>(f).style?.color;

void main() {
  // ডার্ক (ADR-0025): the shell, the bottom bar and the login screen take their colours from the dark palette.
  testWidgets('ডার্ক: হোম shell, header and bottom bar use the dark palette', (t) async {
    await pumpApp(t, theme: 'dark');
    final scaffold = t.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, dark.canvas);
    expect(textColour(t, find.byKey(const Key('shell-title'))), dark.ink);
    final nav = t.widget<Container>(find.byKey(const Key('main-nav')));
    expect((nav.decoration! as BoxDecoration).color, dark.surface);
    final label = find.descendant(of: find.byKey(const Key('nav-/reports')), matching: find.text('রিপোর্ট'));
    expect(textColour(t, label), dark.mutedForeground);
    final entry = t.widget<Container>(find.byKey(const Key('nav-pill-/entry')));
    expect((entry.decoration! as BoxDecoration).color, dark.brand);
  });

  testWidgets('ডার্ক saved on the phone: the very first frame is already dark, with no light flash', (t) async {
    final h = Harness(online: false);
    await t.pumpWidget(ProviderScope(
      overrides: [...h.overrides, bootThemeProvider.overrideWithValue('dark')],
      child: HisabApp(router: buildRouter(), gate: false),
    ));
    final app = t.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(app.themeAnimationDuration, Duration.zero, reason: 'a switch recolours at once');
    await t.pumpWidget(const SizedBox());
    await t.runAsync(h.close);
  });

  testWidgets('লাইট stays the light palette', (t) async {
    await pumpApp(t);
    expect(t.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor, HisabPalette.light.canvas);
    final nav = t.widget<Container>(find.byKey(const Key('main-nav')));
    expect((nav.decoration! as BoxDecoration).color, HisabPalette.light.surface);
  });

  testWidgets('ডার্ক: the login screen uses the dark palette', (t) async {
    final h = Harness(online: true);
    addTearDown(h.close);
    await t.pumpWidget(ProviderScope(
      overrides: [...h.overrides, hisabControllerProvider.overrideWith(() => OnlineOnly(true))],
      child: MaterialApp(theme: hisabTheme(Brightness.dark), home: const LoginScreen()),
    ));
    await t.pump();
    expect(t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, dark.background);
    final box = t.widget<Container>(find.descendant(of: find.byKey(const Key('phone-box')), matching: find.byType(Container)).first);
    expect((box.decoration! as BoxDecoration).color, dark.card);
  });
}
