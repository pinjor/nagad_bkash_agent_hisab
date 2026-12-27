import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/dates.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/money.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// Owner edit and বাতিল in রিপোর্ট (ADR-0017), as the web's report-edit.test.tsx.
final _today = dhakaToday();
const _at = '2026-12-27T04:30:00.000Z';

Map<String, Object?> _line(String id, String type, int paisa,
        {String pocket = 'CASH', String phone = '', String party = '', String status = 'active', bool edited = false}) =>
    {
      'id': id, 'txn_type': type, 'amount_paisa': paisa, 'created_at': _at, 'actor': 'মালিক',
      'pocket_id': pocket, 'phone': phone, 'party': party, 'status': status, 'edited': edited,
    };

final _lines = [
  _line('in1', 'CASH_IN', 50000, pocket: 'BKASH', phone: '01711111111', edited: true),
  _line('out1', 'CASH_OUT', 20000, phone: '01722222222', status: 'void'),
  _line('lend1', 'LEND', 30000, party: 'করিম'),
];

Future<Harness> _open(WidgetTester t, {String role = 'admin'}) async {
  final h = await pumpApp(t, location: '/', role: role, size: const Size(390, 1400));
  h.http.routes['GET /api/reports/days'] = FakeReply(200, {
    'days': [{'date': _today, 'lines': _lines}],
  });
  h.http.routes['GET /api/edits'] = const FakeReply(200, [
    {'action': 'edit', 'before': {'amount_paisa': 40000, 'pocket_id': 'CASH', 'phone': '01711111111', 'party': ''},
     'after': {'amount_paisa': 50000, 'pocket_id': 'BKASH', 'phone': '01711111111', 'party': ''}, 'actor': 'মালিক', 'at': _at},
  ]);
  routerOf(t).go('/reports');
  await _wait(t);
  await t.tap(find.text(bnDayTitle(_today)));
  await _wait(t);
  return h;
}

/// Lets async work and the sheet and dialog animations finish.
Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 600));
  await settle(t);
}

int _posts(Harness h, String route) => h.http.calls('POST $route');

Future<void> _detail(WidgetTester t, String title) async {
  await t.tap(find.text(title));
  await _wait(t);
}

void main() {
  testWidgets('asks for বাতিল lines and leaves them out of the count', (t) async {
    final h = await _open(t);
    expect(h.http.requests.lastWhere((r) => r.path == '/api/reports/days').queryParameters['voided'], '1');
    expect(find.text('২টি হিসাব'), findsWidgets);
    expect(find.text('৩টি হিসাব'), findsNothing);
  });

  testWidgets('a বাতিল line has a badge; an edited line is marked', (t) async {
    await _open(t);
    expect(find.text('বাতিল'), findsOneWidget);
    expect(find.text('এডিট হয়েছে'), findsOneWidget);
  });

  testWidgets('মুছুন asks first, then posts the void and shows বাতিল হয়েছে', (t) async {
    final h = await _open(t);
    h.http.routes['POST /api/transactions/in1/void'] = const FakeReply(200, {'id': 'in1', 'status': 'void'});
    await _detail(t, '01711111111');
    expect(find.text('হিসাবের বিস্তারিত'), findsOneWidget);
    await t.tap(find.byKey(const Key('line-void')));
    await _wait(t);
    expect(find.text('এই হিসাব বাতিল করবেন?'), findsOneWidget);
    expect(find.text('টাকা পকেটে ফিরে যাবে। রিপোর্টে বাতিল লেখা থাকবে।'), findsOneWidget);
    await t.tap(find.text('থাক'));
    await _wait(t);
    expect(_posts(h, '/api/transactions/in1/void'), 0);
    final fetches = h.http.calls('GET /api/reports/days');
    await t.tap(find.byKey(const Key('line-void')));
    await _wait(t);
    await t.tap(find.byKey(const Key('line-void-confirm')));
    await _wait(t);
    expect(_posts(h, '/api/transactions/in1/void'), 1);
    expect(find.text('বাতিল হয়েছে'), findsOneWidget);
    expect(find.byKey(const Key('line-edit')), findsNothing);
    expect(h.http.calls('GET /api/reports/days'), greaterThan(fetches), reason: 'রিপোর্ট reloads');
  });

  testWidgets('এডিট sends amount, pocket and phone, then shows বদলানো হয়েছে', (t) async {
    final h = await _open(t);
    h.http.routes['POST /api/transactions/in1/edit'] =
        const FakeReply(200, {'id': 'in1', 'amount_paisa': 70000, 'pocket_id': 'NAGAD', 'phone': '01711111111', 'party': ''});
    await _detail(t, '01711111111');
    await t.tap(find.byKey(const Key('line-edit')));
    await _wait(t);
    expect(find.text('হিসাব এডিট'), findsOneWidget);
    final amount = find.byKey(const Key('entry-edit-amount'));
    expect((t.widget<TextField>(amount)).controller!.text, '500');
    await t.enterText(amount, '700');
    await t.tap(find.byKey(const Key('pocket-tile-NAGAD')));
    await t.tap(find.byKey(const Key('entry-edit-save')));
    await _wait(t);
    expect(h.http.lastBody('POST /api/transactions/in1/edit'), {'amount_paisa': 70000, 'pocket_id': 'NAGAD', 'phone': '01711111111', 'party': ''});
    expect(find.text('বদলানো হয়েছে'), findsOneWidget);
    expect(find.text(taka(70000)), findsWidgets);
  });

  testWidgets('a refused edit shows why and keeps the sheet', (t) async {
    final h = await _open(t);
    h.http.routes['POST /api/transactions/in1/edit'] = const FakeReply(409, {'error': 'over_balance'});
    await _detail(t, '01711111111');
    await t.tap(find.byKey(const Key('line-edit')));
    await _wait(t);
    await t.tap(find.byKey(const Key('entry-edit-save')));
    await _wait(t);
    expect(find.text('মোট ব্যালেন্স শূন্যের নিচে যাবে'), findsOneWidget);
    expect(find.text('হিসাব এডিট'), findsOneWidget);
  });

  testWidgets('a bad phone is caught before sending', (t) async {
    final h = await _open(t);
    await _detail(t, '01711111111');
    await t.tap(find.byKey(const Key('line-edit')));
    await _wait(t);
    await t.enterText(find.byKey(const Key('entry-edit-phone')), '0171');
    await t.tap(find.byKey(const Key('entry-edit-save')));
    await _wait(t);
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
    expect(_posts(h, '/api/transactions/in1/edit'), 0);
  });

  testWidgets('refuses while this phone still has entries waiting', (t) async {
    final h = await _open(t);
    h.http.routes['POST /api/sync'] = const FakeReply(500, {'error': 'server'});
    await LocalStore(h.db).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100, phone: '01733333333');
    await _detail(t, '01711111111');
    await t.tap(find.byKey(const Key('line-void')));
    await _wait(t);
    await t.tap(find.byKey(const Key('line-void-confirm')));
    await _wait(t);
    expect(find.text('আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন'), findsOneWidget);
    expect(_posts(h, '/api/transactions/in1/void'), 0);
  });

  testWidgets('shows the change history', (t) async {
    await _open(t);
    await _detail(t, '01711111111');
    expect(find.textContaining('${taka(40000)} → ${taka(50000)}'), findsOneWidget);
    expect(find.textContaining('হাতে নগদ → বিকাশ'), findsOneWidget);
  });

  testWidgets('a loan line points to খাতা; a বাতিল line has no buttons', (t) async {
    await _open(t);
    await _detail(t, 'করিম');
    expect(find.text('খাতা থেকে বদলান'), findsOneWidget);
    expect(find.byKey(const Key('line-edit')), findsNothing);
    await t.tap(find.byTooltip('বন্ধ করুন'));
    await _wait(t);
    await _detail(t, '01722222222');
    expect(find.text('বাতিল হয়েছে'), findsOneWidget);
    expect(find.byKey(const Key('line-void')), findsNothing);
  });

  testWidgets('staff can\'t open a line', (t) async {
    await _open(t, role: 'employee');
    await _detail(t, '01711111111');
    expect(find.text('হিসাবের বিস্তারিত'), findsNothing);
  });
}
