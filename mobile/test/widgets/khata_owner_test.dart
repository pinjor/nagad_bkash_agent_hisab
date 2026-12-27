import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/dates.dart';
import 'package:hisab360/core/money.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// খাতা owner edit and বাতিল (ADR-0018), as the web's khata-owner.test.tsx.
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
  dueAt: '2026-12-25T12:00:00.000Z',
  status: 'partial',
  writer: 'লিটন',
  events: [
    CachedLoanEvent(id: 'e1', type: 'open', amountPaisa: 1000000, at: '2026-12-24T10:27:00.000Z', writer: 'লিটন'),
    CachedLoanEvent(id: 'e2', type: 'repayment', amountPaisa: 500000, at: '2026-12-24T10:27:00.000Z', writer: 'লিটন'),
  ],
);

Future<Harness> _open(WidgetTester t, {String role = 'admin', bool online = true}) async {
  final h = await pumpApp(t,
      location: '/people',
      role: role,
      online: online,
      size: const Size(390, 1600),
      cache: sampleCache(pockets: {'CASH': 100000}, people: const [_karim], loans: const [_loan]));
  for (final r in ['POST /api/people/p1/edit', 'POST /api/people/p1/delete', 'POST /api/loans/L1/edit', 'POST /api/loans/L1/void', 'POST /api/loan-events/e2/void']) {
    h.http.routes[r] = const FakeReply(200, {'id': 'x'});
  }
  await _wait(t);
  await tapOn(t, find.text('খাতা দেখি'));
  await tapOn(t, find.text('করিম'));
  await _wait(t);
  return h;
}

Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 600));
  await settle(t);
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await _wait(t);
}

int _posts(Harness h) => h.http.requests.where((r) => r.method == 'POST' && r.path != '/api/sync').length;

void main() {
  testWidgets('মানুষ এডিট saves the name and phone', (t) async {
    final h = await _open(t);
    await _tap(t, 'person-edit');
    expect(find.text('মানুষ এডিট'), findsOneWidget);
    await t.enterText(find.byKey(const Key('person-edit-name')), 'করিম মিয়া');
    await t.enterText(find.byKey(const Key('person-edit-phone')), '01722222222');
    await _tap(t, 'person-edit-save');
    expect(h.http.lastBody('POST /api/people/p1/edit'), {'name': 'করিম মিয়া', 'phone': '01722222222'});
    expect(find.text('বদলানো হয়েছে'), findsOneWidget);
  });

  testWidgets('মানুষ মুছুন names what goes with them, then closes the page', (t) async {
    final h = await _open(t);
    await _tap(t, 'person-void');
    expect(find.text('করিম কে মুছবেন?'), findsOneWidget);
    expect(find.text('১টি ধার আর ১টি ফেরত বাতিল হবে। টাকা পকেটে ফিরে যাবে।'), findsOneWidget);
    await _tap(t, 'owner-confirm');
    expect(h.http.calls('POST /api/people/p1/delete'), 1);
    expect(find.byKey(const Key('person-edit')), findsNothing, reason: 'back on the list');
  });

  testWidgets('ধার এডিট: not below what was repaid, then sends amount, pocket and due date', (t) async {
    final h = await _open(t);
    await _tap(t, 'loan-edit-L1');
    expect(find.text('ধার এডিট'), findsOneWidget);
    final amount = find.byKey(const Key('loan-edit-amount'));
    expect(t.widget<TextField>(amount).controller!.text, '10000');
    await t.enterText(amount, '4000');
    await _tap(t, 'loan-edit-save');
    expect(find.text('ফেরত হয়েছে ${taka(500000)}, এর কম করা যাবে না'), findsOneWidget);
    expect(_posts(h), 0);
    await t.enterText(amount, '12000');
    await _tap(t, 'pocket-tile-NAGAD');
    await _tap(t, 'loan-edit-save');
    expect(h.http.lastBody('POST /api/loans/L1/edit'), {'principal_paisa': 1200000, 'pocket_id': 'NAGAD', 'due_at': dueStamp('2026-12-25')});
    expect(find.text('বদলানো হয়েছে'), findsOneWidget);
  });

  testWidgets('ধার মুছুন says its repayments go too', (t) async {
    final h = await _open(t);
    await _tap(t, 'loan-void-L1');
    expect(find.text('এই ধার বাতিল করবেন?'), findsOneWidget);
    expect(find.text('এর ১টি ফেরতও বাতিল হবে। টাকা পকেটে ফিরে যাবে।'), findsOneWidget);
    await _tap(t, 'owner-confirm');
    expect(h.http.calls('POST /api/loans/L1/void'), 1);
    expect(find.text('বাতিল হয়েছে'), findsOneWidget);
  });

  testWidgets('ফেরত মুছুন asks, থাক keeps it', (t) async {
    final h = await _open(t);
    await _tap(t, 'repay-void-e2');
    expect(find.text('এই ফেরত বাতিল করবেন?'), findsOneWidget);
    expect(find.text('বাকি আবার বাড়বে।'), findsOneWidget);
    await t.tap(find.text('থাক'));
    await _wait(t);
    expect(_posts(h), 0);
    await _tap(t, 'repay-void-e2');
    await _tap(t, 'owner-confirm');
    expect(h.http.calls('POST /api/loan-events/e2/void'), 1);
  });

  testWidgets('offline: refused before sending', (t) async {
    final h = await _open(t, online: false);
    await _tap(t, 'loan-void-L1');
    await _tap(t, 'owner-confirm');
    expect(find.text('বদলাতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(_posts(h), 0);
  });

  testWidgets('staff see no এডিট or মুছুন', (t) async {
    await _open(t, role: 'employee');
    for (final k in ['person-edit', 'person-void', 'loan-edit-L1', 'loan-void-L1', 'repay-void-e2']) {
      expect(find.byKey(Key(k)), findsNothing);
    }
  });
}
