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
    await tapOn(t, _next);
    expect(find.text('ধরন'), findsOneWidget);
    expect(find.text('টাকা ঢুকেছে'), findsOneWidget);
    expect(find.text('হাতে নগদ'), findsOneWidget);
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
    await tapOn(t, _next);
    expect(find.text('৳১২.৫'), findsOneWidget);
    await tapOn(t, _save);
    await settle(t);
    final txn = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single;
    expect(txn.amountPaisa, 1250);
    expect(txn.phone, '01711111111');
  });

  testWidgets('পরবর্তী shows the summary; back returns', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 50000}));
    await _fill(t);
    await tapOn(t, _next);
    expect(find.text('৳৮৮৮'), findsOneWidget);
    for (final row in ['ধরন', 'পকেট', 'ফোন', 'ব্যবহারযোগ্য ব্যালেন্স']) {
      expect(find.text(row), findsOneWidget, reason: row);
    }
    expect(find.text('৳ ৫০০'), findsOneWidget);
    await tapOn(t, headerBack);
    await t.pumpAndSettle();
    expect(_amount, findsOneWidget);
    expect(headerBack, findsNothing);
  });

  testWidgets('pharmacy summary shows medicine and quantity, saves the party', (t) async {
    final h = await pumpApp(t, location: '/entry', online: false);
    await tapOn(t, find.text('ফার্মেসি'));
    await typeInto(t, _item, 'নাপা');
    await typeInto(t, _qty, '২');
    await typeInto(t, _amount, '20');
    await tapOn(t, _next);
    expect(find.text('ওষুধের নাম'), findsOneWidget);
    expect(find.text('নাপা'), findsOneWidget);
    expect(find.text('ফোন'), findsNothing);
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
    await tapOn(t, _next);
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
    await tapOn(t, find.text('ঠিক আছে'));
    await t.pumpAndSettle();
    expect(_amount, findsOneWidget);
    expect(t.widget<TextField>(_amount).controller!.text, '');
    expect(t.widget<TextField>(_phone).controller!.text, '');
  });

  testWidgets('cash out above total balance is refused', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 30000, 'BKASH': 20000}));
    await tapOn(t, find.text('টাকা বের হয়েছে'));
    await _fill(t, amount: '600');
    await tapOn(t, _next);
    expect(find.text('ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না'), findsOneWidget);
    expect(_amount, findsOneWidget);
    await typeInto(t, _amount, '500');
    await tapOn(t, _next);
    expect(find.text('ধরন'), findsOneWidget);
  });

  testWidgets('ব্যবহারযোগ্য ব্যালেন্স shows the total of all pockets', (t) async {
    await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 50000, 'BKASH': 25000}));
    expect(find.text('ব্যবহারযোগ্য ব্যালেন্স: ৳ ৭৫০'), findsOneWidget);
  });

  testWidgets('double tap saves once', (t) async {
    final h = await pumpApp(t, location: '/entry', cache: sampleCache(pockets: {'CASH': 100000}));
    h.http.delay = const Duration(milliseconds: 30);
    await _fill(t);
    await tapOn(t, _next);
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
    await tapOn(t, _next);
    expect(t.takeException(), isNull);
  });
}
