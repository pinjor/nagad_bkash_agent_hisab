import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/app.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/ledger/ledger_view.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/features/shell/app_shell.dart';
import 'package:hisab360/features/shell/page_chrome.dart';

class FakeController extends HisabController {
  FakeController(this.initial);
  final HisabState initial;
  @override
  HisabState build() => initial;
  @override
  Future<void> syncNow() async {}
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
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)), findsOneWidget, reason: label);
    }
  });

  testWidgets('tapping a bottom item navigates', (t) async {
    await pumpShell(t, stateWith());
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('খাতা')));
    await t.pumpAndSettle();
    expect(find.text('কার কাছে কত ধার'), findsOneWidget);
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
    expect(find.text('আজ কত টাকা আছে · অফলাইন · ফোনে ২'), findsOneWidget);
  });

  testWidgets('server slow with nothing pending', (t) async {
    await pumpShell(t, stateWith(serverOk: false));
    expect(find.text('আজ কত টাকা আছে · সার্ভার ধীর'), findsOneWidget);
  });

  testWidgets('employee home and reports titles', (t) async {
    await pumpShell(t, stateWith(role: 'employee'), at: '/reports');
    expect(find.text('আগের হিসাব'), findsWidgets);
    expect(find.text('প্রতিটি হিসাব'), findsOneWidget);
  });

  testWidgets('name chip shows first letter and name; tap shows লগ আউট', (t) async {
    await pumpShell(t, stateWith());
    expect(find.text('ম'), findsOneWidget);
    expect(find.text('মালিক'), findsOneWidget);
    await t.tap(find.byKey(const Key('name-chip')));
    await t.pumpAndSettle();
    expect(find.text('লগ আউট'), findsOneWidget);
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
