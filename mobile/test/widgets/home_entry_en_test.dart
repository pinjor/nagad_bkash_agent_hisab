import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/features/entry/entry_logic.dart';
import 'package:hisab360/features/entry/tothy_logic.dart';
import 'package:hisab360/features/shell/app_shell.dart';

import '../support/screen_harness.dart';

// হোম and নতুন হিসাব in English (ADR-0026).
Future<void> _switchTo(WidgetTester t, Lang lang) async {
  final container = ProviderScope.containerOf(t.element(find.byType(AppShell)));
  unawaited(container.read(hisabControllerProvider.notifier).setLang(lang));
  await settle(t);
}

void main() {
  tearDown(() => currentLang = Lang.bn);

  testWidgets('the owner\'s home is in English', (t) async {
    await pumpApp(t, lang: 'en');
    await t.tap(find.byKey(const Key('balance-peek')));
    await t.pumpAndSettle();
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Cash in today'), findsOneWidget);
    expect(find.text('Cash out today'), findsOneWidget);
    expect(find.text('My pockets'), findsOneWidget);
  });

  testWidgets('a new shop gets the opening card in English', (t) async {
    await pumpApp(t, lang: 'en', configured: false, cache: sampleCache(configured: false));
    expect(find.text('A new ledger, a fresh start'), findsOneWidget);
    expect(find.text('How much money is in your pockets now?'), findsOneWidget);
    expect(find.text('Opening balance'), findsOneWidget);
  });

  testWidgets('staff see the new-entry welcome in English', (t) async {
    await pumpApp(t, lang: 'en', role: 'employee');
    expect(find.text('Cash in or cash out'), findsOneWidget);
  });

  testWidgets('the entry form is in English and says what is missing', (t) async {
    await pumpApp(t, lang: 'en', location: '/entry');
    expect(find.text('Cash in'), findsOneWidget);
    expect(find.text('Cash out'), findsOneWidget);
    expect(find.text('Pocket'), findsWidgets);
    expect(find.text('Amount'), findsWidgets);
    expect(find.text('bKash'), findsOneWidget);
    await tapOn(t, find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Enter the amount'), findsOneWidget);
  });

  test('entry and info problems are in English', () {
    currentLang = Lang.en;
    String problem({String kind = 'CASH_IN', String pocket = 'CASH', String amount = '10', String phone = '01711111111', String item = '', String qty = ''}) =>
        entryProblem(kind: kind, pocket: pocket, amount: amount, phone: phone, item: item, qty: qty, balance: 500);
    expect(problem(amount: 'x'), 'Enter a valid amount');
    expect(problem(amount: ''), 'Enter the amount');
    expect(problem(kind: 'CASH_OUT', amount: '10'), "Can't be more than the usable balance");
    expect(problem(pocket: 'PHARMA'), 'Enter the medicine name');
    expect(problem(pocket: 'PHARMA', item: 'Napa'), 'Enter the quantity');
    expect(problem(pocket: 'MOBILE'), 'Enter the phone model');
    expect(problem(phone: '1'), 'Phone number is 11 digits, starting with 01');
    expect(kindLabel('CASH_OUT'), 'Cash out');
    expect([photoKindLabel('nid'), photoKindLabel('birth'), photoKindLabel('other')], ['NID', 'Birth certificate', 'Other']);
  });

  testWidgets('English, then Bangla, shows today\'s Bangla', (t) async {
    await pumpApp(t, lang: 'en', location: '/entry');
    expect(find.text('Cash in'), findsOneWidget);
    await _switchTo(t, Lang.bn);
    expect(find.text('টাকা ঢুকেছে'), findsOneWidget);
    expect(find.text('Cash in'), findsNothing);
  });
}
