import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/theme/hisab_palette.dart';
import 'package:hisab360/app.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/ledger/ledger_view.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/widgets/hisab_icon.dart';
import 'package:hisab360/features/shell/app_shell.dart';
import 'package:hisab360/features/shell/page_chrome.dart';

class FakeController extends HisabController {
  FakeController(this.initial);
  final HisabState initial;
  @override
  HisabState build() => initial;
  int syncs = 0;
  @override
  Future<void> syncNow() async => syncs++;
}

HisabState stateWith({String role = 'admin', bool online = true, bool serverOk = true, int pending = 0}) =>
    HisabState.initial.copyWith(
      ready: true,
      authed: true,
      online: online,
      serverOk: serverOk,
      pending: pending,
      role: role,
      userName: 'মালিক',
      shopName: 'দোকান',
      digits: Digits.bn,
      view: LedgerView.empty,
    );

Future<void> pumpShell(WidgetTester t, HisabState s, {String at = '/'}) async {
  await t.pumpWidget(ProviderScope(
    overrides: [hisabControllerProvider.overrideWith(() => FakeController(s))],
    child: HisabApp(router: buildRouter(initialLocation: at), gate: false),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('shows the 5 bottom items', (t) async {
    await pumpShell(t, stateWith());
    for (final label in ['হোম', 'নতুন হিসাব', 'খাতা', 'রিপোর্ট', 'সেটিংস']) {
      expect(find.descendant(of: find.byKey(const Key('main-nav')), matching: find.text(label)), findsOneWidget, reason: label);
    }
  });

  testWidgets('tapping a bottom item navigates', (t) async {
    await pumpShell(t, stateWith());
    await t.tap(find.descendant(of: find.byKey(const Key('main-nav')), matching: find.text('খাতা')));
    await t.pumpAndSettle();
    expect(find.text('কার কাছে কত ধার'), findsOneWidget);
  });

  Text navLabel(WidgetTester t, String s) =>
      t.widget<Text>(find.descendant(of: find.byKey(const Key('main-nav')), matching: find.text(s)));
  Color? navFill(WidgetTester t, String to) =>
      (t.widget<AnimatedContainer>(find.byKey(Key('nav-pill-$to'))).decoration as BoxDecoration?)?.color;

  testWidgets('bottom bar: four tabs around a raised নতুন হিসাব; only the open tab is marked', (t) async {
    await pumpShell(t, stateWith(), at: '/people');
    final icons = t
        .widgetList<HisabIcon>(find.descendant(of: find.byKey(const Key('main-nav')), matching: find.byType(HisabIcon)))
        .map((i) => i.name);
    expect(icons, ['house', 'users', 'plus', 'chart-no-axes-combined', 'settings']);
    expect(navLabel(t, 'খাতা').style!.color, HisabPalette.light.brand);
    expect(navLabel(t, 'খাতা').style!.fontWeight, FontWeight.w700);
    expect(navFill(t, '/people'), HisabPalette.light.brandSoft);
    expect(navLabel(t, 'হোম').style!.color, HisabPalette.light.inkMuted);
    expect(navLabel(t, 'হোম').style!.fontWeight, isNot(FontWeight.w700));
    expect(navFill(t, '/'), Colors.transparent);
    final plus = t.widget<Container>(find.byKey(const Key('nav-pill-/entry')));
    expect((plus.decoration as BoxDecoration).shape, BoxShape.circle);
  });

  testWidgets('no tab is marked on /employees, as on the web', (t) async {
    await pumpShell(t, stateWith(), at: '/employees');
    for (final to in ['/', '/people', '/reports', '/settings']) {
      expect(navFill(t, to), Colors.transparent, reason: to);
    }
    expect(navLabel(t, 'সেটিংস').style!.color, HisabPalette.light.inkMuted);
  });

  testWidgets('top bar ends with a bell, not an avatar menu; no dot when all is synced', (t) async {
    await pumpShell(t, stateWith());
    expect(find.byKey(const Key('bell')), findsOneWidget);
    expect(find.byTooltip('নোটিফিকেশন'), findsOneWidget);
    expect(find.byKey(const Key('bell-dot')), findsNothing);
    expect(find.byKey(const Key('name-chip')), findsNothing);
  });

  testWidgets('bell shows a dot when entries wait on the phone, offline, or the server is slow', (t) async {
    for (final s in [stateWith(pending: 1), stateWith(online: false), stateWith(serverOk: false)]) {
      await t.pumpWidget(const SizedBox()); // a fresh ProviderScope per state
      await pumpShell(t, s);
      expect(find.byKey(const Key('bell-dot')), findsOneWidget);
    }
  });

  testWidgets('bell sheet says nothing new when all is synced', (t) async {
    await pumpShell(t, stateWith());
    await t.tap(find.byKey(const Key('bell')));
    await t.pumpAndSettle();
    final sheet = find.byKey(const Key('bell-sheet'));
    expect(find.descendant(of: sheet, matching: find.text('নোটিফিকেশন')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('সব হিসাব সার্ভারে আছে')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('নতুন কিছু নেই।')), findsOneWidget);
  });

  testWidgets('bell sheet lists offline and phone-only entries, with no send button offline', (t) async {
    await pumpShell(t, stateWith(online: false, pending: 2));
    await t.tap(find.byKey(const Key('bell')));
    await t.pumpAndSettle();
    final sheet = find.byKey(const Key('bell-sheet'));
    expect(find.descendant(of: sheet, matching: find.text('আপনি অফলাইনে আছেন')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('২টি হিসাব এখনো ফোনে')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('সব হিসাব সার্ভারে আছে')), findsNothing);
    expect(find.byKey(const Key('bell-sync')), findsNothing);
  });

  testWidgets('bell sheet: এখনই পাঠান syncs and closes the sheet', (t) async {
    final fake = FakeController(stateWith(serverOk: false, pending: 3));
    await t.pumpWidget(ProviderScope(
      overrides: [hisabControllerProvider.overrideWith(() => fake)],
      child: HisabApp(router: buildRouter(initialLocation: '/'), gate: false),
    ));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('bell')));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('bell-sheet')), matching: find.text('সার্ভার ধীর')), findsOneWidget);
    await t.tap(find.byKey(const Key('bell-sync')));
    await t.pumpAndSettle();
    expect(fake.syncs, 1);
    expect(find.byKey(const Key('bell-sheet')), findsNothing);
  });

  testWidgets('top bar fits at 320 px with the sync chip and the bell', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await pumpShell(t, stateWith(online: false, pending: 12), at: '/employees');
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const Key('bell')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  test('title and subtitle per route (Shell.tsx pageTitle/pageNote)', () {
    const cases = {
      '/': ('আজকের হিসাব', 'আজ কত টাকা আছে'),
      '/entry': ('নতুন হিসাব', 'টাকা ঢোকান বা বের করুন'),
      '/people': ('খাতা', 'কার কাছে কত ধার'),
      '/reports': ('রিপোর্ট', 'দিনের হিসাব দেখুন'),
      '/settings': ('সেটিংস', 'দোকান ও পিন'),
      '/employees': ('কর্মচারী', 'যাঁরা হিসাব লেখেন'),
      '/nowhere': ('আমার হিসাব', 'আপনার প্রতিদিনের খাতা'),
    };
    cases.forEach((path, want) {
      expect(shellTitle(path, 'admin', ''), want.$1, reason: path);
      expect(shellNote(path, 'admin', ''), want.$2, reason: path);
    });
    expect(shellTitle('/', 'employee', ''), 'আজকের হিসাব');
    expect(shellNote('/', 'employee', ''), 'নতুন হিসাব লিখুন');
    expect(shellTitle('/reports', 'employee', ''), 'আগের হিসাব');
    expect(shellNote('/reports', 'employee', ''), 'প্রতিটি হিসাব');
    // A detail title replaces the page title.
    expect(shellTitle('/employees', 'admin', 'রহিম'), 'রহিম');
    expect(shellNote('/employees', 'admin', 'রহিম'), 'এই কর্মচারীর কাজ');
    // KI-10 fix: a person's page in খাতা keeps the খাতা subtitle.
    expect(shellNote('/people', 'admin', 'করিম'), 'কার কাছে কত ধার');
    // A detail's own note wins (তথ্য detail under রিপোর্ট).
    expect(shellNote('/reports', 'admin', 'করিম', note: 'গ্রাহকের তথ্যসহ হিসাব'), 'গ্রাহকের তথ্যসহ হিসাব');
    expect(shellNote('/reports', 'admin', '', note: 'x'), 'দিনের হিসাব দেখুন', reason: 'a note without a detail is ignored');
  });

  test('status suffix (Shell.tsx link)', () {
    expect(shellLink(online: false, serverOk: true, pending: 2, digits: Digits.bn), 'অফলাইন · ফোনে ২');
    expect(shellLink(online: false, serverOk: true, pending: 0, digits: Digits.bn), 'অফলাইন');
    expect(shellLink(online: true, serverOk: false, pending: 0, digits: Digits.bn), 'সার্ভার ধীর');
    expect(shellLink(online: true, serverOk: false, pending: 3, digits: Digits.en), 'ফোনে 3');
    expect(shellLink(online: true, serverOk: true, pending: 1, digits: Digits.bn), 'ফোনে ১');
    expect(shellLink(online: true, serverOk: true, pending: 0, digits: Digits.bn), '');
  });

  testWidgets('offline with 2 pending shows the suffix in the header', (t) async {
    await pumpShell(t, stateWith(online: false, pending: 2));
    expect(find.text('আজ কত টাকা আছে'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('sync-chip')), matching: find.text('অফলাইন · ফোনে ২')), findsOneWidget);
  });

  testWidgets('server slow with nothing pending', (t) async {
    await pumpShell(t, stateWith(serverOk: false));
    expect(find.descendant(of: find.byKey(const Key('sync-chip')), matching: find.text('সার্ভার ধীর')), findsOneWidget);
  });

  testWidgets('no sync chip when online with nothing pending', (t) async {
    await pumpShell(t, stateWith());
    expect(find.byKey(const Key('sync-chip')), findsNothing);
  });

  testWidgets('employee home and reports titles', (t) async {
    await pumpShell(t, stateWith(role: 'employee'), at: '/reports');
    expect(find.text('আগের হিসাব'), findsWidgets);
    expect(find.text('প্রতিটি হিসাব'), findsOneWidget);
  });

  testWidgets('a set pageBackProvider shows the back arrow and calls it', (t) async {
    var backs = 0;
    await pumpShell(t, stateWith());
    final container = ProviderScope.containerOf(t.element(find.byType(AppShell)));
    container.read(pageBackProvider.notifier).state = () => backs++;
    await t.pumpAndSettle();
    expect(find.byTooltip('পেছনে'), findsOneWidget);
    await t.tap(find.byTooltip('পেছনে'));
    expect(backs, 1);
  });

  testWidgets('a set pageTitleProvider replaces the title', (t) async {
    await pumpShell(t, stateWith(), at: '/employees');
    final container = ProviderScope.containerOf(t.element(find.byType(AppShell)));
    container.read(pageTitleProvider.notifier).state = 'রহিম';
    await t.pumpAndSettle();
    expect(find.text('রহিম'), findsOneWidget);
    expect(find.text('এই কর্মচারীর কাজ'), findsOneWidget);
  });
}
