import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/widgets/keypad.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

final _sheet = find.byKey(const Key('opening-sheet'));
Finder _key(String label) => find.descendant(of: find.byType(Keypad), matching: find.text(label));
Finder _inSheet(String text) => find.descendant(of: _sheet, matching: find.text(text));

/// Scrolls [f] into view, then taps it (the test font makes everything tall).
Future<void> _tap(WidgetTester t, Finder f, {bool warnIfMissed = true}) async {
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first, warnIfMissed: warnIfMissed);
}

Future<Harness> _open(WidgetTester t, {bool online = true}) async {
  final h = await pumpApp(t, online: online, configured: false, cache: sampleCache(configured: false));
  await _tap(t, find.text('শুরুর হিসাব'));
  await t.pumpAndSettle();
  return h;
}

Future<void> _pin(WidgetTester t, String digits) async {
  for (final d in digits.split('')) {
    await _tap(t, _key(d));
    await t.pump();
  }
}

Future<void> _toPin(WidgetTester t) async {
  await _tap(t, _inSheet('সেভ করুন'));
  await t.pumpAndSettle();
}

Future<void> _save(WidgetTester t) async {
  await _tap(t, _inSheet('সেভ করুন'));
  await settle(t);
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('amounts per pocket and মোট', (t) async {
    await _open(t);
    expect(_inSheet('শুরুর হিসাব'), findsOneWidget);
    await _tap(t, _key('৫০০'));
    await t.pump();
    await _tap(t, _inSheet('বিকাশ'));
    await t.pump();
    await _tap(t, _key('১,০০০'));
    await t.pump();
    expect(_inSheet('৳ ৫০০'), findsOneWidget);
    expect(_inSheet('৳ ১,০০০'), findsOneWidget);
    expect(_inSheet('মোট'), findsOneWidget);
    expect(_inSheet('৳ ১,৫০০'), findsOneWidget);
  });

  testWidgets('choosing a pocket restores its draft', (t) async {
    await _open(t);
    await _tap(t, _key('৫০০'));
    await t.pump();
    await _tap(t, _inSheet('বিকাশ'));
    await t.pump();
    await _tap(t, _inSheet('হাতে নগদ'));
    await t.pump();
    await _tap(t, _key('৫০০'));
    await t.pump();
    expect(_inSheet('৳ ১,০০০'), findsNWidgets(2)); // the cash circle and মোট
  });

  testWidgets('PIN step and পিছনে', (t) async {
    await _open(t);
    await _toPin(t);
    expect(_inSheet('পিন দিন'), findsOneWidget);
    await _tap(t, _inSheet('পিছনে'));
    await t.pumpAndSettle();
    expect(_inSheet('মোট'), findsOneWidget);
  });

  testWidgets('short PIN message', (t) async {
    final h = await _open(t);
    await _toPin(t);
    await _pin(t, '১২');
    await _save(t);
    expect(_inSheet('৪ সংখ্যার পিন দিন।'), findsOneWidget);
    expect(h.http.calls('POST /api/pin/check'), 0);
  });

  testWidgets('bad_pin clears PIN with its message', (t) async {
    final h = await _open(t);
    h.http.routes['POST /api/pin/check'] = const FakeReply(400, {'error': 'bad_pin'});
    await _toPin(t);
    await _pin(t, '১২৩৪');
    await _save(t);
    expect(_inSheet('পিন মিলেনি। আগের পিন দিন।'), findsOneWidget);
    expect(h.http.lastBody('POST /api/pin/check'), {'pin': '1234'});
    await _save(t);
    expect(_inSheet('৪ সংখ্যার পিন দিন।'), findsOneWidget); // the PIN was cleared
  });

  testWidgets('offline shows সেভ হয়নি। আবার চেষ্টা করুন। and saves nothing', (t) async {
    final h = await _open(t, online: false);
    h.http.routes['POST /api/pin/check'] = null;
    await _tap(t, _key('৫০০'));
    await _toPin(t);
    await _pin(t, '১২৩৪');
    await _save(t);
    expect(_inSheet('সেভ হয়নি। আবার চেষ্টা করুন।'), findsOneWidget);
    final txns = await t.runAsync(() => h.db.select(h.db.transactions).get());
    expect(txns, isEmpty);
  });

  testWidgets('success writes one OPENING with a leg per pocket, closes, shows undo for 10s', (t) async {
    final h = await _open(t, online: false);
    h.http.routes['POST /api/pin/check'] = const FakeReply(200, {'ok': true});
    await _tap(t, _key('৫০০'));
    await t.pump();
    await _tap(t, _inSheet('বিকাশ'));
    await t.pump();
    await _tap(t, _key('১,০০০'));
    await _toPin(t);
    await _pin(t, '১২৩৪');
    await _save(t);
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    final txns = await t.runAsync(() => h.db.select(h.db.transactions).get());
    expect(txns!.single.txnType, 'OPENING');
    expect(txns.single.amountPaisa, 150000);
    final legs = await t.runAsync(() => h.db.select(h.db.txnLegs).get());
    expect({for (final l in legs!) l.pocketId: l.amountPaisa}, {'CASH': 50000, 'BKASH': 100000});
    expect(find.text('সেভ হয়েছে'), findsOneWidget);
    expect(find.text('ফিরিয়ে নিন'), findsOneWidget);
    await t.pump(const Duration(seconds: 9));
    expect(find.text('ফিরিয়ে নিন'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('ফিরিয়ে নিন'), findsNothing);
  });

  testWidgets('undo before sync deletes locally and reopens wizard', (t) async {
    final h = await _open(t, online: false);
    h.http.routes['POST /api/pin/check'] = const FakeReply(200, {'ok': true});
    await _tap(t, _key('৫০০'));
    await _toPin(t);
    await _pin(t, '১২৩৪');
    await _save(t);
    await t.pumpAndSettle();
    await _tap(t, find.text('ফিরিয়ে নিন'));
    await settle(t);
    await t.pumpAndSettle();
    final txns = await t.runAsync(() => h.db.select(h.db.transactions).get());
    expect(txns, isEmpty);
    expect(_sheet, findsOneWidget);
    expect(h.http.requests.where((r) => r.path.endsWith('/void')), isEmpty);
  });

  testWidgets('undo after sync posts void', (t) async {
    final h = await _open(t);
    h.http.routes['POST /api/pin/check'] = const FakeReply(200, {'ok': true});
    await _tap(t, _key('৫০০'));
    await _toPin(t);
    await _pin(t, '১২৩৪');
    await _save(t);
    await t.pumpAndSettle();
    // The sync after saving was accepted: the server has it, the phone does not.
    final id = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single.id;
    await t.runAsync(() => (h.db.delete(h.db.transactions)).go());
    h.http.routes['POST /api/transactions/$id/void'] = const FakeReply(200, {'ok': true});
    await _tap(t, find.text('ফিরিয়ে নিন'));
    await settle(t);
    expect(h.http.calls('POST /api/transactions/$id/void'), 1);
  });

  testWidgets('undo failure message', (t) async {
    final h = await _open(t);
    h.http.routes['POST /api/pin/check'] = const FakeReply(200, {'ok': true});
    await _tap(t, _key('৫০০'));
    await _toPin(t);
    await _pin(t, '১২৩৪');
    await _save(t);
    await t.pumpAndSettle();
    await t.runAsync(() => (h.db.delete(h.db.transactions)).go());
    // No void route: the server answers 404.
    await _tap(t, find.text('ফিরিয়ে নিন'));
    await settle(t);
    expect(find.text('ফিরিয়ে নেওয়া যায়নি। আবার চেষ্টা করুন।'), findsOneWidget);
  });

  testWidgets('double tap saves once', (t) async {
    final h = await _open(t, online: false);
    h.http.routes['POST /api/pin/check'] = const FakeReply(200, {'ok': true});
    h.http.delay = const Duration(milliseconds: 30);
    await _tap(t, _key('৫০০'));
    await _toPin(t);
    await _pin(t, '১২৩৪');
    await _tap(t, _inSheet('সেভ করুন'));
    await _tap(t, _inSheet('সেভ করুন'), warnIfMissed: false);
    await settle(t);
    await settle(t);
    await t.pumpAndSettle();
    expect(h.http.calls('POST /api/pin/check'), 1);
    final txns = await t.runAsync(() => h.db.select(h.db.transactions).get());
    expect(txns, hasLength(1));
  });
}
