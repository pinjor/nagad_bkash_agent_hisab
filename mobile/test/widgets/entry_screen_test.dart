import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/money.dart';

import '../support/screen_harness.dart';

final _phone = find.byKey(const Key('entry-phone'));
final _amount = find.byKey(const Key('entry-amount'));
final _item = find.byKey(const Key('entry-item'));
final _qty = find.byKey(const Key('entry-qty'));
final _next = find.text('পরবর্তী');
final _save = find.byKey(const Key('entry-save'));
final _sheet = find.byKey(const Key('confirm-sheet'));
Finder _inSheet(String text) => find.descendant(of: _sheet, matching: find.text(text));

Future<void> _openSheet(WidgetTester t) async {
  await tapOn(t, _next);
  await t.pumpAndSettle();
}

Future<void> _fill(WidgetTester t, {String phone = '01711111111', String amount = '888'}) async {
  await typeInto(t, _phone, phone);
  await typeInto(t, _amount, amount);
}

void main() {
  testWidgets('defaults to টাকা ঢুকেছে and হাতে নগদ', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 100000}));
    expect(find.text('টাকা ঢুকেছে'), findsOneWidget);
    expect(find.text('টাকা বের হয়েছে'), findsOneWidget);
    await _fill(t);
    await _openSheet(t);
    expect(_inSheet('ধরন'), findsOneWidget);
    expect(_inSheet('টাকা ঢুকেছে'), findsWidgets);
    expect(_inSheet('হাতে নগদ'), findsOneWidget);
  });

  testWidgets('fields go পকেট, then টাকার পরিমাণ, then ফোন; ওষুধ fields come after the amount', (t) async {
    await pumpApp(t, location: '/entry');
    double top(Finder f) => t.getTopLeft(f).dy;
    final pockets = find.text('পকেট');
    expect(top(find.text('টাকা ঢুকেছে')), lessThan(top(pockets)), reason: 'the kind toggle stays first');
    expect(top(pockets), lessThan(top(find.text('হাতে নগদ'))));
    expect(top(find.text('ফার্মেসি')), lessThan(top(_amount)), reason: 'every pocket is above the amount');
    expect(top(_amount), lessThan(top(_phone)));
    await tapOn(t, find.text('ফার্মেসি'));
    expect(top(_amount), lessThan(top(_item)));
    expect(top(_item), lessThan(top(_qty)));
  });

  testWidgets('pharmacy and mobile hide the phone field', (t) async {
    await pumpApp(t, location: '/entry');
    expect(_phone, findsOneWidget);
    await tapOn(t, find.text('ফার্মেসি'));
    expect(_phone, findsNothing);
    expect(_item, findsOneWidget);
    expect(_qty, findsOneWidget);
    expect(find.text('ওষুধের নাম'), findsOneWidget);
    await tapOn(t, find.text('মোবাইল'));
    expect(_phone, findsNothing);
    expect(_qty, findsNothing);
    expect(find.text('মোবাইলের নাম'), findsOneWidget);
  });

  testWidgets('Bangla digits typed in phone and amount', (t) async {
    final h = await pumpApp(t, location: '/entry', online: false, cache: sampleCache(pockets: {'CASH': 100000}));
    await _fill(t, phone: '০১৭১১১১১১১১', amount: '১২.৫');
    expect(find.text('01711111111'), findsOneWidget);
    await _openSheet(t);
    expect(find.text('৳১২.৫'), findsOneWidget);
    await tapOn(t, _save);
    await settle(t);
    final txn = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single;
    expect(txn.amountPaisa, 1250);
    expect(txn.phone, '01711111111');
  });

  testWidgets('পরবর্তী opens the confirm sheet; পেছনে closes it and keeps the form', (t) async {
    final h = await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 50000}));
    await _fill(t);
    await _openSheet(t);
    expect(_inSheet('৳৮৮৮'), findsOneWidget);
    for (final row in ['ধরন', 'পকেট', 'ফোন', 'ব্যবহারযোগ্য ব্যালেন্স']) {
      expect(_inSheet(row), findsOneWidget, reason: row);
    }
    expect(_inSheet('৳ ৫০০'), findsOneWidget);
    expect(_inSheet('01711111111'), findsOneWidget);
    await tapOn(t, _inSheet('পেছনে'));
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(t.widget<TextField>(_amount).controller!.text, '888');
    final txns = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!;
    expect(txns, isEmpty);
  });

  testWidgets('pharmacy summary shows medicine and quantity, saves the party', (t) async {
    final h = await pumpApp(t, location: '/entry', online: false);
    await tapOn(t, find.text('ফার্মেসি'));
    await typeInto(t, _item, 'নাপা');
    await typeInto(t, _qty, '২');
    await typeInto(t, _amount, '20');
    await _openSheet(t);
    expect(_inSheet('ওষুধের নাম'), findsOneWidget);
    expect(_inSheet('নাপা'), findsOneWidget);
    expect(_inSheet('ফোন'), findsNothing);
    await tapOn(t, _save);
    await settle(t);
    final txn = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single;
    expect(txn.party, 'নাপা × ২');
    expect(txn.phone, '');
  });

  testWidgets('save writes one CASH_IN with its leg, resets, shows the popup and syncs', (t) async {
    final h = await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 100000}));
    final syncsBefore = h.http.calls('POST /api/sync');
    await tapOn(t, find.text('বিকাশ'));
    await _fill(t);
    await _openSheet(t);
    await tapOn(t, _save);
    await settle(t);
    final txns = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!;
    expect(txns.single.txnType, 'CASH_IN');
    expect(txns.single.date, dhakaToday());
    final legs = (await t.runAsync(() => h.db.select(h.db.txnLegs).get()))!;
    expect(legs.single.pocketId, 'BKASH');
    expect(legs.single.amountPaisa, 88800);
    expect(find.text('হিসাব সেভ হয়েছে'), findsOneWidget);
    expect(find.text('টাকা ঢুকেছে · বিকাশ · ৳ ৮৮৮'), findsOneWidget);
    expect(h.http.calls('POST /api/sync'), greaterThan(syncsBefore));
    await t.pump(const Duration(milliseconds: 2600)); // the saved toast closes itself
    await t.pumpAndSettle();
    expect(_amount, findsOneWidget);
    expect(t.widget<TextField>(_amount).controller!.text, '');
    expect(t.widget<TextField>(_phone).controller!.text, '');
  });

  testWidgets('cash out above total balance is refused', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 30000, 'BKASH': 20000}));
    await tapOn(t, find.text('টাকা বের হয়েছে'));
    await _fill(t, amount: '600');
    await _openSheet(t);
    expect(find.text('ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না'), findsOneWidget);
    expect(_amount, findsOneWidget);
    await typeInto(t, _amount, '500');
    await _openSheet(t);
    expect(_inSheet('ধরন'), findsOneWidget);
  });

  testWidgets('ব্যবহারযোগ্য ব্যালেন্স shows the total of all pockets', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 50000, 'BKASH': 25000}));
    expect(find.text('ব্যবহারযোগ্য ব্যালেন্স: ৳ ৭৫০'), findsOneWidget);
  });

  testWidgets('double tap saves once', (t) async {
    final h = await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 100000}));
    h.http.delay = const Duration(milliseconds: 30);
    await _fill(t);
    await _openSheet(t);
    await t.ensureVisible(_save);
    await t.pump();
    await t.tap(_save);
    await t.tap(_save, warnIfMissed: false);
    await settle(t);
    h.http.delay = Duration.zero; // let the delayed sync and refresh replies drain (fake time)
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 50));
      await settle(t);
    }
    final txns = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!;
    expect(txns, hasLength(1));
  });

  testWidgets('no overflow at 320 wide', (t) async {
    const big = 999999999900;
    await pumpApp(t, location: '/entry', size: const Size(320, 640), cache: sampleCache(pockets: {'CASH': big}));
    await tapOn(t, find.text('ফার্মেসি'));
    await typeInto(t, _item, 'নাপা এক্সট্রা ৫০০ মিলিগ্রাম ট্যাবলেট');
    await typeInto(t, _qty, '১০০০০');
    await typeInto(t, _amount, '9999999999');
    await _openSheet(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('confirm sheet values line up on the right', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 100000}));
    await _fill(t);
    await _openSheet(t);
    final sheet = t.getRect(_sheet);
    for (final v in ['টাকা ঢুকেছে', '01711111111', '৳ ১,০০০']) {
      final r = t.getRect(find.descendant(of: _sheet, matching: find.text(v)).last);
      expect(sheet.right - r.right, lessThan(60), reason: v); // sheet padding + line padding only
    }
  });

  testWidgets('পেছনে on the confirm sheet does not bring the keyboard back', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 100000}));
    await _fill(t); // leaves the amount field focused
    await _openSheet(t);
    await tapOn(t, _inSheet('পেছনে'));
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>(), isNull);
  });
}
