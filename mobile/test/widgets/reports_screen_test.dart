import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/dates.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/money.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

final _today = dhakaToday();
const _at = '2026-12-24T04:30:00.000Z';

Map<String, Object?> _line(String id, String type, int paisa,
        {String pocket = 'CASH', String phone = '', String party = '', String actor = 'লিটন'}) =>
    {
      'id': id,
      'txn_type': type,
      'amount_paisa': paisa,
      'created_at': _at,
      'actor': actor,
      'pocket_id': pocket,
      'phone': phone,
      'party': party,
    };

void _serve(Harness h, List<Map<String, Object?>> lines, {String? date}) =>
    h.http.routes['GET /api/reports/days'] = FakeReply(200, {
      'days': [
        if (lines.isNotEmpty) {'date': date ?? _today, 'lines': lines},
      ],
    });

final _two = [
  _line('s1', 'CASH_IN', 250000, pocket: 'BKASH', phone: '01711111111'),
  _line('s2', 'LEND', 50000, party: 'করিম'),
];

Future<Harness> _open(WidgetTester t,
    {String role = 'admin',
    bool online = true,
    List<Map<String, Object?>>? lines,
    String location = '/reports',
    Digits digits = Digits.bn,
    Size size = const Size(390, 844)}) async {
  final h = await pumpApp(t, location: '/', role: role, online: online, digits: digits, size: size);
  _serve(h, lines ?? _two);
  routerOf(t).go(location);
  await settle(t);
  return h;
}

Map<String, String> _lastQuery(Harness h) =>
    h.http.requests.lastWhere((r) => r.path == '/api/reports/days').queryParameters.map((k, v) => MapEntry(k, '$v'));

final _filter = find.byKey(const Key('report-filter'));

void main() {
  testWidgets('default request is range=today, kind and pocket empty; a bad range link opens on আজ', (t) async {
    final h = await _open(t);
    expect(_lastQuery(h), {'range': 'today', 'kind': '', 'pocket': '', 'voided': '1'});
    routerOf(t).go('/reports?pocket=&kind=&range=bad');
    await settle(t);
    expect(_lastQuery(h)['range'], 'today');
  });

  testWidgets('owner sees এই সময়ে with hint; staff sees lines only', (t) async {
    await _open(t);
    expect(find.text('এই সময়ে'), findsOneWidget);
    expect(find.text('আজ · সব ধরন · সব পকেট · ২টি হিসাব'), findsOneWidget);
    expect(find.text('দিন ধরে'), findsOneWidget);
    expect(find.text(bnDayTitle(_today)), findsOneWidget);
    expect(find.text('ঢুকেছে'), findsWidgets);
  });

  testWidgets('staff sees lines only', (t) async {
    await _open(t, role: 'employee');
    expect(find.text('আগের হিসাব'), findsOneWidget);
    expect(find.text('এই সময়ে'), findsNothing);
    expect(find.text('ঢুকেছে'), findsNothing);
    await tapOn(t, find.text(bnDayTitle(_today)));
    expect(find.text('01711111111'), findsOneWidget);
    expect(find.text('ঢুকেছে'), findsNothing);
  });

  testWidgets('offline message and pending lines only, no request', (t) async {
    final h = await _open(t, online: false);
    await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'CASH_OUT', pocketId: 'NAGAD', amountPaisa: 7000, phone: '01722222222'));
    await settle(t);
    expect(find.text('অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।'), findsOneWidget);
    expect(h.http.calls('GET /api/reports/days'), 0);
    expect(find.text('আজ · সব ধরন · সব পকেট · ১টি হিসাব'), findsOneWidget);
    await tapOn(t, find.text(bnDayTitle(_today)));
    expect(find.text('01722222222'), findsOneWidget);
    expect(find.textContaining('ফোনে আছে'), findsOneWidget);
  });

  testWidgets('server error shows রিপোর্ট আসেনি', (t) async {
    final h = await pumpApp(t);
    h.http.routes['GET /api/reports/days'] = const FakeReply(500, {'error': 'boom'});
    routerOf(t).go('/reports');
    await settle(t);
    expect(find.text('রিপোর্ট আসেনি'), findsOneWidget);
    expect(find.text('এই ফিল্টারে কোনো হিসাব নেই।'), findsOneWidget);
  });

  testWidgets('filter sheet chips, custom dates, সব মুছুন resets to আজ', (t) async {
    final h = await _open(t);
    await tapOn(t, _filter);
    await t.pumpAndSettle();
    expect(find.text('সময়, ধরন, আর পকেট বেছে নিন। তারপর দেখুন চাপুন।'), findsOneWidget);
    expect(find.text('সব মুছুন'), findsNothing);
    await tapOn(t, find.text('আজ').last);
    await settle(t);
    expect(_lastQuery(h)['range'], 'today');
    await tapOn(t, find.text('ফেরত'));
    await tapOn(t, find.text('বিকাশ').last);
    await settle(t);
    expect(_lastQuery(h), {'range': 'today', 'kind': 'REPAY', 'pocket': 'BKASH', 'voided': '1'});
    await tapOn(t, find.byKey(const Key('report-from')));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    await settle(t);
    final q = _lastQuery(h);
    expect(q['range'], 'custom');
    expect(q['from'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(q.containsKey('to'), isFalse);
    await tapOn(t, find.text('সব মুছুন'));
    await settle(t);
    expect(_lastQuery(h), {'range': 'today', 'kind': '', 'pocket': '', 'voided': '1'});
    expect(find.text('সব মুছুন'), findsNothing);
    await tapOn(t, find.text('দেখুন'));
    await t.pumpAndSettle();
    expect(find.text('সময়, ধরন, আর পকেট বেছে নিন। তারপর দেখুন চাপুন।'), findsNothing);
  });

  testWidgets('day row opens detail; a stat chip narrows and a second tap clears; back closes', (t) async {
    await _open(t);
    await tapOn(t, find.text(bnDayTitle(_today)));
    expect(find.text('২টি হিসাব'), findsOneWidget);
    expect(find.text('আজ · সব ধরন · সব পকেট'), findsOneWidget);
    expect(find.text('এই সময়ে'), findsNothing);
    expect(find.text('করিম'), findsOneWidget);

    await tapOn(t, find.byKey(Key('stat-$_today-pocket:BKASH')));
    expect(find.text('১টি হিসাব'), findsOneWidget);
    expect(find.text('আজ · বিকাশ · সব পকেট'), findsOneWidget);
    expect(find.text('01711111111'), findsOneWidget);
    expect(find.text('করিম'), findsNothing);
    await tapOn(t, find.byKey(Key('stat-$_today-pocket:BKASH')));
    expect(find.text('করিম'), findsOneWidget);
    await tapOn(t, headerBack);
    expect(find.text('এই সময়ে'), findsOneWidget);
  });

  testWidgets('range chips change the request; zero totals are left out of এই সময়ে', (t) async {
    final h = await _open(t);
    expect(find.text('বের হয়েছে'), findsNothing); // no CASH_OUT in the sample
    await tapOn(t, find.byKey(const Key('range-30')));
    await settle(t);
    expect(_lastQuery(h)['range'], '30');
    expect(find.text('৩০ দিন · সব ধরন · সব পকেট · ২টি হিসাব'), findsOneWidget);
  });

  testWidgets('staff day view has no stat chips', (t) async {
    await _open(t, role: 'employee');
    await tapOn(t, find.text(bnDayTitle(_today)));
    expect(find.byKey(Key('stat-$_today-pocket:BKASH')), findsNothing);
  });

  testWidgets('focused pocket view from /reports?pocket=BKASH&kind=&range=all; back goes home', (t) async {
    final h = await _open(t, location: '/reports?pocket=BKASH&kind=&range=all', lines: [_two.first]);
    expect(_lastQuery(h), {'range': 'all', 'kind': '', 'pocket': 'BKASH', 'voided': '1'});
    expect(find.text('বিকাশ'), findsWidgets);
    expect(find.text('১টি হিসাব'), findsOneWidget);
    expect(find.text('01711111111'), findsOneWidget);
    expect(find.text('এই সময়ে'), findsNothing);
    expect(find.text('খুঁজুন'), findsNothing);
    await tapOn(t, headerBack);
    await settle(t);
    expect(routerOf(t).state.uri.path, '/');
  });

  testWidgets('focused kind view with nothing says এই ফিল্টারে কোনো হিসাব নেই।', (t) async {
    await _open(t, location: '/reports?pocket=&kind=LEND&range=bad', lines: const []);
    expect(find.text('ধার দিয়েছি'), findsOneWidget);
    expect(find.text('০টি হিসাব'), findsOneWidget);
    expect(find.text('এই ফিল্টারে কোনো হিসাব নেই।'), findsOneWidget);
  });

  testWidgets('card shows title, chip, pocket, time, pending mark, writer', (t) async {
    final h = await _open(t);
    await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'FLEXI', pocketId: 'FLEXI', amountPaisa: 2000, phone: '01733333333'));
    await settle(t);
    await tapOn(t, find.text(bnDayTitle(_today)));
    expect(find.text('01711111111'), findsOneWidget);
    expect(find.text('টাকা ঢুকেছে'), findsOneWidget);
    expect(find.text('৳ ২,৫০০'), findsWidgets);
    expect(find.text('বিকাশ · ${bnTime(_at)}'), findsOneWidget);
    expect(find.text('লিখেছে লিটন'), findsNWidgets(2));
    expect(find.text('ধার দিয়েছি'), findsWidgets);
    expect(find.text('01733333333'), findsOneWidget);
    expect(find.textContaining(' · ফোনে আছে'), findsOneWidget);
    expect(find.text('লিখেছে মালিক'), findsOneWidget);
  });

  testWidgets('a pending entry written while open appears without reopening', (t) async {
    final h = await _open(t, lines: const []);
    expect(find.text('এই ফিল্টারে কোনো হিসাব নেই।'), findsOneWidget);
    await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 10000));
    await settle(t);
    expect(find.text('এই ফিল্টারে কোনো হিসাব নেই।'), findsNothing);
    expect(find.text(bnDayTitle(_today)), findsOneWidget);
    expect(find.text('আজ · সব ধরন · সব পকেট · ১টি হিসাব'), findsOneWidget);
  });

  testWidgets('search finds lines and says কিছু মেলেনি।', (t) async {
    await _open(t);
    await tapOn(t, find.text('খুঁজুন'));
    final box = find.byKey(const Key('report-search'));
    expect(find.text('দিন, নাম, পকেট, টাকা'), findsOneWidget);
    await typeInto(t, box, 'করিম');
    expect(find.text('আজ · সব ধরন · সব পকেট · ১টি হিসাব'), findsOneWidget);
    await typeInto(t, box, 'zzz');
    expect(find.text('কিছু মেলেনি।'), findsOneWidget);
  });

  testWidgets('English digits: amounts and counts switch, day titles stay Bangla', (t) async {
    await _open(t, digits: Digits.en);
    expect(find.text('আজ · সব ধরন · সব পকেট · 2টি হিসাব'), findsOneWidget);
    expect(find.text('৳ 2,500'), findsWidgets);
    expect(find.text(bnDayTitle(_today)), findsOneWidget);
    expect(find.textContaining('2টি হিসাব'), findsWidgets);
  });

  testWidgets('no overflow at 320 wide', (t) async {
    const big = 99999999900;
    await _open(t, size: const Size(320, 700), lines: [
      _line('b1', 'CASH_IN', big, pocket: 'BKASH', phone: '01711111111'),
      _line('b2', 'CASH_OUT', big, pocket: 'NAGAD', phone: '01722222222'),
      _line('b3', 'LEND', big, party: 'অনেক লম্বা নামের একজন মানুষ'),
      _line('b4', 'REPAY_OUT', big, pocket: 'ROCKET'),
    ]);
    expect(t.takeException(), isNull);
    expect(find.text('৳ ৯৯,৯৯,৯৯,৯৯৯'), findsWidgets);
    await tapOn(t, find.text(bnDayTitle(_today)));
    expect(t.takeException(), isNull);
  });
}
