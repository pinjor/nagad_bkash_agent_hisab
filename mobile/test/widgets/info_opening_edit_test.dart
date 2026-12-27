import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// তথ্য এডিট and শুরুর হিসাব এডিট (ADR-0019), as the web's info-opening-edit.test.tsx.
Map<String, dynamic> _rec({String status = 'active'}) => {
      'txn_id': 't1',
      'date': '2026-12-27',
      'created_at': 1766640000000,
      'txn_type': 'CASH_IN',
      'amount_paisa': 50000,
      'pocket_id': 'BKASH',
      'status': status,
      'phone': '01722222222',
      'name': 'রহিম',
      'address': '',
      'remarks': '',
      'writer': 'লিটন',
      'photo_count': 0,
    };

Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 600));
  await settle(t);
}

Future<Harness> _info(WidgetTester t, {String role = 'admin', String status = 'active'}) async {
  final h = await pumpApp(t, location: '/reports', role: role, size: const Size(390, 1400));
  h.http.routes['GET /api/info'] = FakeReply(200, {'from': 'a', 'to': 'b', 'records': [_rec(status: status)]});
  h.http.routes['POST /api/info/t1/edit'] = const FakeReply(200, {'txn_id': 't1', 'phone': '01722222222', 'name': 'x', 'address': '', 'remarks': ''});
  await tapOn(t, find.text('তথ্য'));
  await settle(t);
  await tapOn(t, find.text('রহিম'));
  await _wait(t);
  return h;
}

Future<Harness> _settings(WidgetTester t, {String role = 'admin', Map<String, dynamic>? opening}) async {
  final h = await pumpApp(t, role: role, size: const Size(390, 1600), cache: sampleCache(pockets: {'CASH': 100000}));
  h.http.routes['GET /api/employees'] = const FakeReply(200, []);
  h.http.routes['GET /api/opening'] = FakeReply(200, opening ?? {'id': 'o1', 'pockets': {'CASH': 100000, 'BKASH': 50000}});
  h.http.routes['POST /api/opening/edit'] = const FakeReply(200, {'id': 'o1', 'pockets': {}, 'amount_paisa': 0});
  routerOf(t).go('/settings');
  await _wait(t);
  return h;
}

int _posts(Harness h) => h.http.requests.where((r) => r.method == 'POST' && r.path != '/api/sync').length;
String _text(WidgetTester t, String key) => t.widget<TextField>(find.byKey(Key(key))).controller!.text;

void main() {
  testWidgets('তথ্য এডিট saves name, address and remarks and shows them', (t) async {
    final h = await _info(t);
    await tapOn(t, find.byKey(const Key('info-edit')));
    await _wait(t);
    expect(find.text('তথ্য এডিট'), findsOneWidget);
    await t.enterText(find.byKey(const Key('info-edit-name')), 'রহিম উদ্দিন');
    await t.enterText(find.byKey(const Key('info-edit-address')), 'বাজার রোড');
    await t.enterText(find.byKey(const Key('info-edit-remarks')), 'নিয়মিত');
    await tapOn(t, find.byKey(const Key('info-edit-save')));
    await _wait(t);
    expect(h.http.lastBody('POST /api/info/t1/edit'), {'name': 'রহিম উদ্দিন', 'address': 'বাজার রোড', 'remarks': 'নিয়মিত'});
    expect(find.text('বদলানো হয়েছে'), findsOneWidget);
    expect(find.text('বাজার রোড'), findsOneWidget);
    expect(find.text('রহিম উদ্দিন'), findsWidgets, reason: 'the page title follows');
  });

  testWidgets('তথ্য এডিট needs a name', (t) async {
    final h = await _info(t);
    await tapOn(t, find.byKey(const Key('info-edit')));
    await _wait(t);
    await t.enterText(find.byKey(const Key('info-edit-name')), '  ');
    await tapOn(t, find.byKey(const Key('info-edit-save')));
    await _wait(t);
    expect(find.text('নাম দিন'), findsOneWidget);
    expect(_posts(h), 0);
  });

  testWidgets('no তথ্য এডিট for staff or a বাতিল record', (t) async {
    await _info(t, role: 'employee');
    expect(find.byKey(const Key('info-edit')), findsNothing);
  });

  testWidgets('no তথ্য এডিট for a বাতিল record', (t) async {
    await _info(t, status: 'void');
    expect(find.byKey(const Key('info-edit')), findsNothing);
  });

  testWidgets('শুরুর হিসাব এডিট loads each pocket and sends only what changed', (t) async {
    final h = await _settings(t);
    await tapOn(t, find.byKey(const Key('open-opening')));
    await _wait(t);
    expect(find.text('শুরুর হিসাব এডিট'), findsOneWidget);
    expect(_text(t, 'opening-CASH'), '1000');
    expect(_text(t, 'opening-BKASH'), '500');
    expect(_text(t, 'opening-ROCKET'), '0');
    await t.enterText(find.byKey(const Key('opening-BKASH')), '800');
    await t.enterText(find.byKey(const Key('opening-ROCKET')), '200');
    await tapOn(t, find.byKey(const Key('opening-save')));
    await _wait(t);
    expect(h.http.lastBody('POST /api/opening/edit'), {'pockets': {'BKASH': 80000, 'ROCKET': 20000}});
    expect(find.text('বদলানো হয়েছে'), findsOneWidget);
  });

  testWidgets('a refused opening edit says why', (t) async {
    final h = await _settings(t);
    h.http.routes['POST /api/opening/edit'] = const FakeReply(409, {'error': 'over_balance'});
    await tapOn(t, find.byKey(const Key('open-opening')));
    await _wait(t);
    await t.enterText(find.byKey(const Key('opening-CASH')), '10');
    await tapOn(t, find.byKey(const Key('opening-save')));
    await _wait(t);
    expect(find.text('মোট ব্যালেন্স শূন্যের নিচে যাবে'), findsOneWidget);
  });

  testWidgets('with no opening yet it says so', (t) async {
    await _settings(t, opening: {'id': null, 'pockets': <String, int>{}});
    await tapOn(t, find.byKey(const Key('open-opening')));
    await _wait(t);
    expect(find.text('শুরুর হিসাব এখনো দেওয়া হয়নি'), findsOneWidget);
    expect(find.byKey(const Key('opening-save')), findsNothing);
  });

  testWidgets('staff see no শুরুর হিসাব', (t) async {
    await _settings(t, role: 'employee');
    expect(find.byKey(const Key('open-opening')), findsNothing);
  });
}
