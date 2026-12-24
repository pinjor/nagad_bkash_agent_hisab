import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/db/local_store.dart';

import '../support/screen_harness.dart';

final _peek = find.byKey(const Key('balance-peek'));

Finder _inPeek(String text) => find.descendant(of: _peek, matching: find.text(text));

Future<void> _show(WidgetTester t) async {
  await t.tap(_peek);
  await t.pumpAndSettle();
}

Future<void> _see(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('staff sees a welcome with নতুন হিসাব, and no money', (t) async {
    await pumpApp(t, role: 'employee');
    expect(find.byKey(const Key('hero-add')), findsOneWidget);
    expect(find.text('টাকা ঢোকান বা বের করুন'), findsOneWidget);
    expect(_peek, findsNothing);
    expect(find.text('আজকের'), findsNothing);
    await t.tap(find.byKey(const Key('hero-add')));
    await t.pumpAndSettle();
    expect(routerOf(t).state.uri.toString(), '/entry');
  });

  testWidgets('money is hidden until the balance card is tapped; a second tap hides it again', (t) async {
    await pumpApp(t, cache: sampleCache(pockets: {'CASH': 50000, 'BKASH': 25000}));
    expect(_inPeek('ব্যালেন্স দেখুন'), findsOneWidget);
    expect(find.text('৳ ৭৫০'), findsNothing);
    expect(find.text('৳ ••••'), findsWidgets);
    await _show(t);
    expect(_inPeek('৳ ৭৫০'), findsOneWidget);
    await t.tap(_peek);
    await t.pumpAndSettle();
    expect(_inPeek('৳ ৭৫০'), findsNothing);
    expect(_inPeek('ব্যালেন্স দেখুন'), findsOneWidget);
  });

  testWidgets('all seven pockets and both ধার figures are listed', (t) async {
    await pumpApp(t, cache: sampleCache(pockets: {'FLEXI': 500000}, lendOpen: 100100, borrowOpen: 1000000));
    await _show(t);
    expect(find.text('৳ ১,০০১'), findsOneWidget);
    expect(find.text('৳ ১০,০০০'), findsOneWidget);
    for (final name in ['হাতে নগদ', 'বিকাশ', 'নগদ', 'রকেট', 'ফ্লেক্সিলোড', 'ফার্মেসি', 'মোবাইল']) {
      await _see(t, find.text(name));
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.text('৳ ৫,০০০'), findsWidgets);
  });

  testWidgets('pocket, ধার and today taps open the focused report URLs', (t) async {
    await pumpApp(t);
    await _see(t, find.byKey(const Key('home-pocket-BKASH')));
    await t.tap(find.byKey(const Key('home-pocket-BKASH')));
    await t.pumpAndSettle();
    expect(routerOf(t).state.uri.toString(), '/reports?pocket=BKASH&kind=&range=all');

    routerOf(t).go('/');
    await t.pumpAndSettle();
    await _see(t, find.byKey(const Key('home-dhar-BORROW')));
    await t.tap(find.byKey(const Key('home-dhar-BORROW')));
    await t.pumpAndSettle();
    expect(routerOf(t).state.uri.toString(), '/reports?pocket=&kind=BORROW&range=all');

    routerOf(t).go('/');
    await t.pumpAndSettle();
    await _see(t, find.text('আজ ধার দিয়েছি'));
    await t.tap(find.text('আজ ধার দিয়েছি'));
    await t.pumpAndSettle();
    expect(routerOf(t).state.uri.toString(), '/reports?pocket=&kind=LEND&range=today');
  });

  testWidgets('আজকের shows the merged today totals', (t) async {
    await pumpApp(t,
        cache: sampleCache(
            today: const TodayTotals(salePaisa: 25000100, cashOutPaisa: 0, lendPaisa: 100100, borrowPaisa: 1000000)));
    await _show(t);
    expect(find.text('আজকের'), findsOneWidget);
    expect(find.text('৳ ২,৫০,০০১'), findsOneWidget);
    expect(find.text('আজ ঢুকেছে'), findsOneWidget);
    expect(find.text('আজ বের হয়েছে'), findsOneWidget);
    expect(find.text('৳ ১,০০১'), findsOneWidget);
    expect(find.text('৳ ১০,০০০'), findsOneWidget);
  });

  testWidgets('a new shop gets the শুরুর হিসাব card', (t) async {
    await pumpApp(t, configured: false, cache: sampleCache(configured: false));
    expect(find.text('নতুন খাতা, নতুন শুরু'), findsOneWidget);
    expect(find.text('আপনার পকেটে এখন কত টাকা আছে?'), findsOneWidget);
    expect(find.text('শুরুর হিসাব'), findsOneWidget);
  });

  testWidgets('a configured shop has no start card and no pending note', (t) async {
    await pumpApp(t);
    expect(find.byKey(const Key('start-card')), findsNothing);
    expect(find.byKey(const Key('pending-note')), findsNothing);
    expect(find.text('শুরুর হিসাব'), findsNothing);
  });

  testWidgets('a pending entry shows the pending note', (t) async {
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
    await _show(t);
    expect(_inPeek('৳ ৫০০'), findsOneWidget);
    await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 10000));
    await settle(t);
    expect(_inPeek('৳ ৬০০'), findsOneWidget);
  });

  testWidgets('no cache shows ৳ ০ for the total and today', (t) async {
    await pumpApp(t, online: false);
    await _show(t);
    expect(_inPeek('৳ ০'), findsOneWidget);
    expect(find.text('৳ ০'), findsAtLeastNWidgets(7)); // total + 4 today + 2 ধার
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
    await _show(t);
    await _see(t, find.byKey(const Key('home-pocket-MOBILE')));
    expect(t.takeException(), isNull);
  });

  testWidgets('pocket amounts sit at the right edge of their row', (t) async {
    await pumpApp(t, cache: sampleCache(pockets: {'CASH': 50000}));
    final row = t.getRect(find.byKey(const Key('home-pocket-CASH')));
    final amount = t.getRect(find.descendant(of: find.byKey(const Key('home-pocket-CASH')), matching: find.text('৳ ••••')));
    expect(row.right - amount.right, lessThan(48)); // only the padding and the chevron after it
  });
}
