import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/dates.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

const _created = '2026-12-01T04:00:00.000Z';
const _last = '2026-12-24T04:30:00.000Z';

Map<String, Object?> _staff(String id, String name,
        {String phone = '01722222222', String pin = '2222', String? last = _last, List<Object> activity = const []}) =>
    {
      'id': id,
      'name': name,
      'phone': phone,
      'pin': pin,
      'created_at': _created,
      'txn_count': 12,
      'cash_in_paisa': 250000,
      'cash_out_paisa': 70000,
      'flexi_paisa': 3000,
      'lend_count': 2,
      'borrow_count': 1,
      'person_count': 4,
      'last_at': last,
      'activity': activity,
    };

final _rahim = _staff('e1', 'রহিম', activity: [
  {'at': _last, 'kind': 'person', 'detail': 'করিম', 'amount_paisa': 0},
]);
final _karim = _staff('e2', 'করিম', phone: '', pin: '', last: null);

Future<Harness> _open(WidgetTester t, {String role = 'admin', bool online = true, List<Object>? staff}) async {
  final h = await pumpApp(t, role: role, online: online);
  h.http.routes['GET /api/employees'] = FakeReply(200, staff ?? [_rahim, _karim]);
  routerOf(t).go('/employees');
  await settle(t);
  return h;
}

Future<void> _openDetail(WidgetTester t, String name) async {
  await tapOn(t, find.text(name).first);
  await settle(t);
}

Future<void> _drain(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 50));
    await settle(t);
  }
}

final _add = find.text('যোগ করুন');

void main() {
  testWidgets('non-owner text', (t) async {
    final h = await _open(t, role: 'employee');
    expect(find.text('শুধু মালিক দেখতে পারেন।'), findsOneWidget);
    expect(h.http.calls('GET /api/employees'), 0);
  });

  testWidgets('list with stats and count', (t) async {
    await _open(t);
    expect(find.text('সবাই'), findsOneWidget);
    expect(find.text('২ জন'), findsOneWidget);
    expect(find.text('রহিম'), findsOneWidget);
    expect(find.text('01722222222 · যোগ ${bnStamp(_created)}'), findsOneWidget);
    expect(find.text('ফোন নেই · যোগ ${bnStamp(_created)}'), findsOneWidget);
    expect(find.text('হিসাব'), findsNWidgets(2));
    expect(find.text('১২টি'), findsNWidgets(2));
    expect(find.text('৳ ২,৫০০'), findsNWidgets(2));
    expect(find.text('৳ ৭০০'), findsNWidgets(2));
    expect(find.text('৩টি'), findsNWidgets(2));
  });

  testWidgets('empty list text', (t) async {
    await _open(t, staff: const []);
    expect(find.text('০ জন'), findsOneWidget);
    expect(find.text('এখনো কোনো কর্মচারী নেই।'), findsOneWidget);
  });

  testWidgets('list error', (t) async {
    final h = await pumpApp(t);
    h.http.routes['GET /api/employees'] = const FakeReply(500, {'error': 'x'});
    routerOf(t).go('/employees');
    await settle(t);
    expect(find.text('তালিকা আসেনি'), findsOneWidget);
  });

  testWidgets('add validations in order, offline sends nothing, conflicts, success reloads', (t) async {
    final h = await _open(t, staff: const []);
    await tapOn(t, find.text('নতুন কর্মচারী'));
    await t.pumpAndSettle();
    await tapOn(t, _add);
    expect(find.text('নাম দিন'), findsOneWidget);
    await typeInto(t, find.byKey(const Key('staff-name')), ' সুমন ');
    await tapOn(t, _add);
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
    await typeInto(t, find.byKey(const Key('staff-phone')), '০১৭৩৩৩৩৩৩৩৩');
    await tapOn(t, _add);
    expect(find.text('৪ সংখ্যার পিন দিন'), findsOneWidget);
    await typeInto(t, find.byKey(const Key('staff-pin')), '৩৩৩৩');

    h.setOnline(false);
    await settle(t);
    await tapOn(t, _add);
    expect(find.text('কর্মচারী যোগ করতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(h.http.calls('POST /api/employees'), 0);
    h.setOnline(true);
    await settle(t);

    h.http.routes['POST /api/employees'] = const FakeReply(409, {'error': 'name_taken'});
    await tapOn(t, _add);
    await settle(t);
    expect(h.http.lastBody('POST /api/employees'), {'name': 'সুমন', 'phone': '01733333333', 'pin': '3333'});
    expect(find.text('এই নাম আছে'), findsOneWidget);
    h.http.routes['POST /api/employees'] = const FakeReply(409, {'error': 'phone_taken'});
    await tapOn(t, _add);
    await settle(t);
    expect(find.text('এই ফোন আছে'), findsOneWidget);
    h.http.routes['POST /api/employees'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, _add);
    await settle(t);
    expect(find.text('যোগ হয়নি'), findsOneWidget);

    h.http.routes['POST /api/employees'] = const FakeReply(200, {'id': 'e9'});
    h.http.routes['GET /api/employees'] = FakeReply(200, [_staff('e9', 'সুমন', phone: '01733333333')]);
    final loads = h.http.calls('GET /api/employees');
    await tapOn(t, _add);
    await settle(t);
    await t.pumpAndSettle();
    expect(_add, findsNothing);
    expect(h.http.calls('GET /api/employees'), loads + 1);
    expect(find.text('সুমন'), findsOneWidget);
    expect(find.text('১ জন'), findsOneWidget);
  });

  testWidgets('double tap adds once', (t) async {
    final h = await _open(t, staff: const []);
    h.http.routes['POST /api/employees'] = const FakeReply(200, {'id': 'e9'});
    await tapOn(t, find.text('নতুন কর্মচারী'));
    await t.pumpAndSettle();
    await typeInto(t, find.byKey(const Key('staff-name')), 'সুমন');
    await typeInto(t, find.byKey(const Key('staff-phone')), '01733333333');
    await typeInto(t, find.byKey(const Key('staff-pin')), '3333');
    h.http.delay = const Duration(milliseconds: 30);
    await t.tap(_add);
    await t.tap(_add);
    await settle(t);
    h.http.delay = Duration.zero;
    await _drain(t);
    expect(h.http.calls('POST /api/employees'), 1);
  });

  testWidgets('detail title, subtitle and hint', (t) async {
    await _open(t);
    await _openDetail(t, 'রহিম');
    expect(find.text('রহিম'), findsWidgets);
    expect(find.text('এই কর্মচারীর কাজ'), findsOneWidget);
    expect(find.text('01722222222 · যোগ ${bnStamp(_created)} · শেষ কাজ ${bnStamp(_last)}'), findsOneWidget);
    for (final label in ['ঢুকিয়েছে', 'বের করেছে', 'ফ্লেক্সি', 'ধার দিয়েছে', 'ধার নিয়েছে', 'মানুষ', 'মোট হিসাব']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('৪ জন'), findsOneWidget);
    expect(find.text('নতুন মানুষ করিম · ${bnStamp(_last)}'), findsOneWidget);
    await tapOn(t, headerBack);
    expect(find.text('সবাই'), findsOneWidget);
    await _openDetail(t, 'করিম');
    expect(find.text('ফোন নেই · যোগ ${bnStamp(_created)}'), findsOneWidget);
  });

  testWidgets('phone change paths', (t) async {
    final h = await _open(t);
    await _openDetail(t, 'রহিম');
    await tapOn(t, find.byTooltip('ফোন বদলান'));
    final field = find.byKey(const Key('staff-next-phone'));
    await typeInto(t, field, '0172');
    await tapOn(t, find.byTooltip('ফোন সেভ করুন'));
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
    await typeInto(t, field, '01744444444');
    h.setOnline(false);
    await settle(t);
    await tapOn(t, find.byTooltip('ফোন সেভ করুন'));
    expect(find.text('ফোন বদলাতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(h.http.calls('POST /api/employees/e1/phone'), 0);
    h.setOnline(true);
    await settle(t);
    h.http.routes['POST /api/employees/e1/phone'] = const FakeReply(409, {'error': 'phone_taken'});
    await tapOn(t, find.byTooltip('ফোন সেভ করুন'));
    await settle(t);
    expect(find.text('এই ফোন আছে'), findsOneWidget);
    h.http.routes['POST /api/employees/e1/phone'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, find.byTooltip('ফোন সেভ করুন'));
    await settle(t);
    expect(find.text('ফোন বদলায়নি'), findsOneWidget);
    h.http.routes['POST /api/employees/e1/phone'] = const FakeReply(200, {'phone': '01744444444'});
    await tapOn(t, find.byTooltip('ফোন সেভ করুন'));
    await settle(t);
    expect(h.http.lastBody('POST /api/employees/e1/phone'), {'phone': '01744444444'});
    expect(find.text('ফোন বদলেছে'), findsOneWidget);
    expect(find.text('ফোন বদলায়নি'), findsNothing);
    expect(field, findsNothing);
    expect(find.text('01744444444'), findsOneWidget);
  });

  testWidgets('PIN change paths', (t) async {
    final h = await _open(t);
    await _openDetail(t, 'রহিম');
    final change = find.byKey(const Key('pin-change'));
    await tapOn(t, change);
    final field = find.byKey(const Key('staff-next-pin'));
    await typeInto(t, field, '12');
    await tapOn(t, change);
    expect(find.text('৪ সংখ্যার পিন দিন'), findsOneWidget);
    await typeInto(t, field, '৯৮৭৬');
    h.setOnline(false);
    await settle(t);
    await tapOn(t, change);
    expect(find.text('পিন বদলাতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(h.http.calls('POST /api/employees/e1/pin'), 0);
    h.setOnline(true);
    await settle(t);
    h.http.routes['POST /api/employees/e1/pin'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, change);
    await settle(t);
    expect(find.text('পিন বদলায়নি'), findsOneWidget);
    h.http.routes['POST /api/employees/e1/pin'] = const FakeReply(200, {'pin': '9876'});
    await tapOn(t, change);
    await settle(t);
    expect(h.http.lastBody('POST /api/employees/e1/pin'), {'pin': '9876'});
    expect(find.text('পিন বদলেছে'), findsOneWidget);
    expect(find.text('9876'), findsOneWidget);
  });

  testWidgets('see PIN', (t) async {
    await _open(t);
    await _openDetail(t, 'রহিম');
    expect(find.text('••••'), findsOneWidget);
    await tapOn(t, find.byTooltip('পিন দেখুন'));
    expect(find.text('2222'), findsOneWidget);
    await tapOn(t, find.byTooltip('পিন লুকান'));
    expect(find.text('••••'), findsOneWidget);
    await tapOn(t, headerBack);
    await _openDetail(t, 'করিম');
    await tapOn(t, find.byTooltip('পিন দেখুন'));
    expect(find.text('এখনো সেভ নেই'), findsOneWidget);
  });

  testWidgets('empty timeline text', (t) async {
    await _open(t);
    await _openDetail(t, 'করিম');
    expect(find.text('কাজ'), findsOneWidget);
    expect(find.text('এখনো কোনো কাজ নেই'), findsOneWidget);
  });

  testWidgets('no overflow at 320 wide', (t) async {
    final h = await pumpApp(t, size: const Size(320, 700));
    h.http.routes['GET /api/employees'] = FakeReply(200, [_rahim]);
    routerOf(t).go('/employees');
    await settle(t);
    expect(t.takeException(), isNull);
    await _openDetail(t, 'রহিম');
    expect(t.takeException(), isNull);
  });
}
