import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/app.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/money.dart' show dhakaToday;
import 'package:hisab360/core/providers.dart';
import 'package:hisab360/core/theme/hisab_palette.dart';
import 'package:hisab360/core/theme/hisab_theme.dart';
import 'package:hisab360/features/auth/login_screen.dart';
import 'package:hisab360/features/reports/report_stats.dart';
import 'package:hisab360/features/settings/profile_parts.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';
import 'login_screen_test.dart' show OnlineOnly;

const dark = HisabPalette.dark;

const _karim = CachedPerson(id: 'p1', name: 'করিম', phone: '01711111111', writer: 'লিটন');
const _loan = CachedLoan(
  id: 'L1',
  personId: 'p1',
  personName: 'করিম',
  direction: 'lend',
  principalPaisa: 1000000,
  remainingPaisa: 500000,
  pocketId: 'BKASH',
  openedAt: '2026-12-24T10:27:00.000Z',
  status: 'partial',
  writer: 'লিটন',
  events: [CachedLoanEvent(id: 'e1', type: 'open', amountPaisa: 1000000, at: '2026-12-24T10:27:00.000Z', writer: 'লিটন')],
);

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

  testWidgets('ডার্ক: হোম balance card stays a deep green with light text', (t) async {
    await pumpApp(t, theme: 'dark');
    final card = t.widget<Material>(find.byKey(const Key('balance-peek')));
    expect(card.color, dark.bannerFill);
    expect(textColour(t, find.text('আমার পকেট')), dark.bannerMuted);
  });

  testWidgets('ডার্ক: নতুন হিসাব headings use the dark ink', (t) async {
    await pumpApp(t, location: '/entry', theme: 'dark');
    expect(textColour(t, find.text('পকেট').first), dark.ink);
  });

  testWidgets('ডার্ক: খাতা list and a person page use the dark palette', (t) async {
    await pumpApp(t,
        location: '/people',
        theme: 'dark',
        cache: sampleCache(pockets: {'CASH': 100000}, people: const [_karim], loans: const [_loan]));
    await settle(t);
    await tapOn(t, find.text('খাতা দেখি'));
    final avatar = t.widget<CircleAvatar>(find.byType(CircleAvatar).first);
    expect(avatar.backgroundColor, dark.brandSoft);
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    expect(textColour(t, find.text('আমি দিয়েছি').first), dark.owed);
  });

  testWidgets('ডার্ক: সেটিংস profile card, head and tiles use the dark palette', (t) async {
    await pumpApp(t, location: '/settings', theme: 'dark');
    await tapOn(t, find.byKey(const Key('open-profile')));
    await t.pumpAndSettle();
    final head = t.widget<Container>(find.descendant(of: find.byType(ProfileHead), matching: find.byType(Container)).first);
    expect((head.decoration! as BoxDecoration).color, dark.bannerFill);
    final tile = t.widget<Container>(find.descendant(of: find.byType(ProfileTile), matching: find.byType(Container)).first);
    expect((tile.decoration! as BoxDecoration).color, dark.brandSoft);
    expect(textColour(t, find.descendant(of: find.byType(ProfileTile).first, matching: find.text('ফোন'))), dark.profileInk);
  });

  testWidgets('ডার্ক: রিপোর্ট stat labels use the dark ink', (t) async {
    final h = await pumpApp(t, theme: 'dark');
    final now = DateTime.now().toUtc().toIso8601String();
    h.http.routes['GET /api/reports/days'] = FakeReply(200, {
      'days': [
        {'date': dhakaToday(), 'lines': [
          {'id': 's1', 'txn_type': 'CASH_IN', 'amount_paisa': 250000, 'created_at': now, 'actor': 'মালিক',
           'pocket_id': 'CASH', 'phone': '', 'party': ''},
        ]},
      ],
    });
    routerOf(t).go('/reports');
    await settle(t);
    final label = find.descendant(of: find.byType(StatLine).first, matching: find.byType(RichText)).first;
    expect(t.widget<RichText>(label).text.style?.color, dark.foreground, reason: 'the label inherits the dark body text colour');
  });

  testWidgets('ডার্ক: কর্মচারী cards use the dark palette', (t) async {
    final h = await pumpApp(t, theme: 'dark');
    h.http.routes['GET /api/employees'] = const FakeReply(200, [
      {'id': 'e1', 'name': 'রহিম', 'phone': '01722222222', 'pin': '2222', 'created_at': '2026-12-01T04:00:00.000Z',
       'txn_count': 1, 'cash_in_paisa': 0, 'cash_out_paisa': 0, 'flexi_paisa': 0, 'lend_count': 0, 'borrow_count': 0,
       'person_count': 0, 'last_at': null, 'activity': []},
    ]);
    routerOf(t).go('/employees');
    await settle(t);
    final avatar = t.widget<CircleAvatar>(find.byType(CircleAvatar).first);
    expect(avatar.backgroundColor, dark.brandSoft);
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
