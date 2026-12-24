import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/db/local_store.dart';

import '../support/screen_harness.dart';

final _peek = find.byKey(const Key('balance-peek'));

Finder _inPeek(String text) => find.descendant(of: _peek, matching: find.text(text));

Future<void> _openFold(WidgetTester t) async {
  await t.tap(find.text('আরো দেখুন'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('staff sees only নতুন হিসাব', (t) async {
    await pumpApp(t, role: 'employee');
    expect(find.byKey(const Key('hero-add')), findsOneWidget);
    expect(find.text('ব্যালেন্স দেখুন'), findsNothing);
    expect(find.text('আমার পকেট'), findsNothing);
    expect(find.text('আজকের'), findsNothing);
    expect(find.text('আজকের খাতা'), findsNothing);
  });

  testWidgets('balance shows total 460ms after tap and hides on second tap', (t) async {
    await pumpApp(t, cache: sampleCache(pockets: {'CASH': 50000, 'BKASH': 25000}));
    expect(_inPeek('ব্যালেন্স দেখুন'), findsWidgets);
    await t.tap(_peek);
    await t.pump(const Duration(milliseconds: 450));
    expect(_inPeek('৳ ৭৫০'), findsNothing);
    await t.pump(const Duration(milliseconds: 20));
    expect(_inPeek('৳ ৭৫০'), findsOneWidget);
    await t.tap(_peek);
    await t.pump();
    expect(_inPeek('৳ ৭৫০'), findsNothing);
  });

  testWidgets('আরো দেখুন reveals the other pockets and ধার; label becomes কম দেখুন', (t) async {
    await pumpApp(t, cache: sampleCache(pockets: {'FLEXI': 500000}, lendOpen: 100100, borrowOpen: 1000000));
    expect(find.text('হাতে নগদ'), findsOneWidget);
    expect(find.text('ফ্লেক্সিলোড'), findsNothing);
    await _openFold(t);
    for (final name in ['ফ্লেক্সিলোড', 'ফার্মেসি', 'মোবাইল', 'ধার দিয়েছি', 'ধার নিয়েছি']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.text('৳ ৫,০০০'), findsOneWidget);
    expect(find.text('৳ ১,০০১'), findsOneWidget);
    expect(find.text('কম দেখুন'), findsOneWidget);
    await t.tap(find.text('কম দেখুন'));
    await t.pumpAndSettle();
    expect(find.text('ফ্লেক্সিলোড'), findsNothing);
  });

  testWidgets('pocket, ধার and today-band taps open the focused report URLs', (t) async {
    await pumpApp(t);
    await t.tap(find.text('বিকাশ'));
    await t.pumpAndSettle();
    expect(routerOf(t).state.uri.toString(), '/reports?pocket=BKASH&kind=&range=all');

    routerOf(t).go('/');
    await t.pumpAndSettle();
    await _openFold(t);
    await t.tap(find.text('ধার নিয়েছি'));
    await t.pumpAndSettle();
    expect(routerOf(t).state.uri.toString(), '/reports?pocket=&kind=BORROW&range=all');

    routerOf(t).go('/');
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('আজ ধার দিয়েছি'), 200);
    await t.tap(find.text('আজ ধার দিয়েছি'));
    await t.pumpAndSettle();
    expect(routerOf(t).state.uri.toString(), '/reports?pocket=&kind=LEND&range=today');
  });

  testWidgets('today band shows the merged today totals', (t) async {
    await pumpApp(t,
        cache: sampleCache(
            today: const TodayTotals(salePaisa: 25000100, cashOutPaisa: 0, lendPaisa: 100100, borrowPaisa: 1000000)));
    expect(find.text('আজকের'), findsOneWidget);
    expect(find.text('৳ ২,৫০,০০১'), findsOneWidget);
    expect(find.text('আজ ঢুকেছে'), findsOneWidget);
    expect(find.text('আজ বের হয়েছে'), findsOneWidget);
    expect(find.text('৳ ১,০০১'), findsOneWidget);
    expect(find.text('৳ ১০,০০০'), findsOneWidget);
  });

  testWidgets('recent card text for a new shop', (t) async {
    await pumpApp(t, configured: false, cache: sampleCache(configured: false));
    expect(find.text('নতুন খাতা, নতুন শুরু'), findsOneWidget);
    expect(find.text('আপনার পকেটে এখন কত টাকা আছে?'), findsOneWidget);
    expect(find.text('শুরুর হিসাব'), findsOneWidget);
  });

  testWidgets('recent card text for a configured shop; no শুরুর হিসাব', (t) async {
    await pumpApp(t);
    expect(find.text('শুরুর হিসাব সেভ হয়েছে'), findsOneWidget);
    expect(find.text('আজকের হিসাব সার্ভারে'), findsOneWidget);
    expect(find.text('শুরুর হিসাব'), findsNothing);
  });

  testWidgets('recent card text with a pending entry', (t) async {
    final h = await pumpApp(t, online: false);
    await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100));
    await settle(t);
    expect(find.text('১টি সার্ভারে যায়নি'), findsOneWidget);
    expect(find.text('অনলাইনে এলে ফোনের কপি মুছে যাবে'), findsOneWidget);
  });

  testWidgets('staff never gets শুরুর হিসাব', (t) async {
    await pumpApp(t, role: 'employee', configured: false, cache: sampleCache(configured: false));
    expect(find.text('শুরুর হিসাব'), findsNothing);
  });

  testWidgets('home updates when a pending entry is written', (t) async {
    final h = await pumpApp(t, online: false, cache: sampleCache(pockets: {'CASH': 50000}));
    expect(find.text('৳ ৫০০'), findsOneWidget);
    await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 10000));
    await settle(t);
    expect(find.text('৳ ৬০০'), findsOneWidget);
  });

  testWidgets('no cache shows ৳ ০ everywhere', (t) async {
    await pumpApp(t, online: false);
    expect(find.text('৳ ০'), findsNWidgets(8)); // 4 pockets + 4 today cells
  });

  testWidgets('no overflow at 320 wide', (t) async {
    const big = 999999999900;
    await pumpApp(t,
        size: const Size(320, 640),
        cache: sampleCache(
          pockets: {'CASH': big, 'BKASH': big, 'NAGAD': big, 'ROCKET': big, 'FLEXI': big},
          lendOpen: big,
          borrowOpen: big,
          today: const TodayTotals(salePaisa: big, cashOutPaisa: big, lendPaisa: big, borrowPaisa: big),
        ));
    await t.tap(_peek);
    await t.pump(const Duration(milliseconds: 500));
    await _openFold(t);
    expect(t.takeException(), isNull);
  });
}
