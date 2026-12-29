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

  testWidgets('নতুন কর্মচারী floats at the bottom right and opens the add sheet', (t) async {
    await _open(t);
    final fab = find.byKey(const Key('staff-add'));
    expect(fab, findsOneWidget);
    final box = t.getRect(fab);
    final screen = t.view.physicalSize / t.view.devicePixelRatio;
    expect(box.right, greaterThan(screen.width - 40), reason: 'right edge');
    expect(box.center.dx, greaterThan(screen.width / 2), reason: 'right half');
    expect(box.bottom, greaterThan(screen.height * 0.7), reason: 'near the bottom');
    await t.tap(fab);
    await t.pumpAndSettle();
    expect(_add, findsOneWidget);
    await t.tap(find.byTooltip('বন্ধ করুন'));
    await t.pumpAndSettle();
    await _openDetail(t, 'রহিম');
    expect(find.byKey(const Key('staff-add')), findsNothing, reason: 'not on a staff page');
  });

  testWidgets('edit sheet: checks in order, offline sends nothing, conflicts, saves only what changed', (t) async {
    final h = await _open(t);
    await _openDetail(t, 'রহিম');
    await tapOn(t, find.byKey(const Key('staff-edit')));
    await t.pumpAndSettle();
    final name = find.byKey(const Key('staff-edit-name'));
    final phone = find.byKey(const Key('staff-edit-phone'));
    final pin = find.byKey(const Key('staff-edit-pin'));
    final save = find.byKey(const Key('staff-edit-save'));
    expect(t.widget<TextField>(name).controller!.text, 'রহিম');
    expect(t.widget<TextField>(phone).controller!.text, '01722222222');

    await typeInto(t, name, '  ');
    await tapOn(t, save);
    expect(find.text('নাম দিন'), findsOneWidget);
    await typeInto(t, name, ' রহিম মিয়া ');
    await typeInto(t, phone, '0172');
    await tapOn(t, save);
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
    await typeInto(t, phone, '০১৭৪৪৪৪৪৪৪৪');
    await typeInto(t, pin, '12');
    await tapOn(t, save);
    expect(find.text('৪ সংখ্যার পিন দিন'), findsOneWidget);
    await typeInto(t, pin, '');

    h.setOnline(false);
    await settle(t);
    await tapOn(t, save);
    expect(find.text('বদলাতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(h.http.calls('POST /api/employees/e1/name'), 0);
    h.setOnline(true);
    await settle(t);

    h.http.routes['POST /api/employees/e1/name'] = const FakeReply(409, {'error': 'name_taken'});
    await tapOn(t, save);
    await settle(t);
    expect(h.http.lastBody('POST /api/employees/e1/name'), {'name': 'রহিম মিয়া'});
    expect(find.text('এই নাম আছে'), findsOneWidget);
    expect(h.http.calls('POST /api/employees/e1/phone'), 0, reason: 'stops at the first refusal');

    h.http.routes['POST /api/employees/e1/name'] = const FakeReply(200, {'name': 'রহিম মিয়া'});
    h.http.routes['POST /api/employees/e1/phone'] = const FakeReply(409, {'error': 'phone_taken'});
    await tapOn(t, save);
    await settle(t);
    expect(find.text('এই ফোন আছে'), findsOneWidget);

    h.http.routes['POST /api/employees/e1/phone'] = const FakeReply(200, {'phone': '01744444444'});
    await tapOn(t, save);
    await settle(t);
    await t.pumpAndSettle();
    expect(save, findsNothing, reason: 'the sheet closes');
    expect(h.http.lastBody('POST /api/employees/e1/phone'), {'phone': '01744444444'});
    expect(h.http.calls('POST /api/employees/e1/pin'), 0, reason: 'an empty PIN keeps the old one');
    expect(find.text('সেভ হয়েছে'), findsOneWidget);
    expect(find.text('রহিম মিয়া'), findsWidgets);
    expect(find.text('01744444444'), findsOneWidget);
  });

  testWidgets('edit sheet with only a new PIN sends only the PIN; 500 says সেভ হয়নি', (t) async {
    final h = await _open(t);
    await _openDetail(t, 'রহিম');
    await tapOn(t, find.byKey(const Key('staff-edit')));
    await t.pumpAndSettle();
    await typeInto(t, find.byKey(const Key('staff-edit-pin')), '৯৮৭৬');
    h.http.routes['POST /api/employees/e1/pin'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, find.byKey(const Key('staff-edit-save')));
    await settle(t);
    expect(find.text('সেভ হয়নি'), findsOneWidget);
    h.http.routes['POST /api/employees/e1/pin'] = const FakeReply(200, {'pin': '9876'});
    await tapOn(t, find.byKey(const Key('staff-edit-save')));
    await settle(t);
    await t.pumpAndSettle();
    expect(h.http.lastBody('POST /api/employees/e1/pin'), {'pin': '9876'});
    expect(h.http.calls('POST /api/employees/e1/name'), 0);
    expect(h.http.calls('POST /api/employees/e1/phone'), 0);
    await tapOn(t, find.byTooltip('পিন দেখুন'));
    expect(find.text('9876'), findsOneWidget);
  });

  testWidgets('বন্ধ করুন asks first; offline and errors say so; then the member moves to বন্ধ আছে', (t) async {
    final h = await _open(t);
    await _openDetail(t, 'রহিম');
    final off = find.byKey(const Key('staff-off'));
    await tapOn(t, off);
    await t.pumpAndSettle();
    expect(find.text('রহিম কে বন্ধ করবেন?'), findsOneWidget);
    expect(find.text('বন্ধ করলে আর লগইন করতে পারবে না। আগের হিসাব থেকে যাবে।'), findsOneWidget);
    await t.tap(find.text('থাক'));
    await t.pumpAndSettle();
    expect(h.http.calls('POST /api/employees/e1/active'), 0);

    h.setOnline(false);
    await settle(t);
    await tapOn(t, off);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('staff-off-confirm')));
    await t.pumpAndSettle();
    expect(find.text('বন্ধ করতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(h.http.calls('POST /api/employees/e1/active'), 0);
    h.setOnline(true);
    await settle(t);

    h.http.routes['POST /api/employees/e1/active'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, off);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('staff-off-confirm')));
    await settle(t);
    await t.pumpAndSettle();
    expect(find.text('বন্ধ হয়নি'), findsOneWidget);

    h.http.routes['POST /api/employees/e1/active'] = const FakeReply(200, {'active': false});
    await tapOn(t, off);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('staff-off-confirm')));
    await settle(t);
    await t.pumpAndSettle();
    expect(h.http.lastBody('POST /api/employees/e1/active'), {'active': false});
    expect(find.text('বন্ধ আছে'), findsOneWidget);
    expect(find.byKey(const Key('staff-on')), findsOneWidget);
    expect(find.byKey(const Key('staff-edit')), findsNothing);
    await tapOn(t, headerBack);
    expect(find.text('১ জন'), findsWidgets, reason: 'সবাই 1, বন্ধ আছে 1');
    expect(find.text('বন্ধ আছে'), findsOneWidget);
  });

  testWidgets('switched-off staff are listed under বন্ধ আছে and can be switched back on', (t) async {
    final h = await _open(t, staff: [_rahim, {..._karim, 'active': false}]);
    expect(h.http.requests.where((r) => r.path == '/api/employees').last.queryParameters['all'], '1');
    expect(find.text('বন্ধ আছে'), findsOneWidget);
    await tapOn(t, find.text('বন্ধ আছে')); // folded until tapped (2026-12-29)
    await t.pumpAndSettle();
    await _openDetail(t, 'করিম');
    expect(find.byKey(const Key('staff-edit')), findsNothing);
    expect(find.byKey(const Key('staff-off')), findsNothing);
    final on = find.byKey(const Key('staff-on'));
    h.setOnline(false);
    await settle(t);
    await tapOn(t, on);
    await settle(t);
    expect(find.text('চালু করতে ইন্টারনেট লাগবে'), findsOneWidget);
    h.setOnline(true);
    await settle(t);
    h.http.routes['POST /api/employees/e2/active'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, on);
    await settle(t);
    expect(find.text('চালু হয়নি'), findsOneWidget);
    h.http.routes['POST /api/employees/e2/active'] = const FakeReply(200, {'active': true});
    await tapOn(t, on);
    await settle(t);
    expect(h.http.lastBody('POST /api/employees/e2/active'), {'active': true});
    expect(find.byKey(const Key('staff-off')), findsOneWidget);
    expect(find.byKey(const Key('staff-edit')), findsOneWidget);
    await tapOn(t, headerBack);
    expect(find.text('বন্ধ আছে'), findsNothing);
    expect(find.text('২ জন'), findsOneWidget);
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
    h.http.routes['GET /api/employees'] = FakeReply(200, [_rahim, {..._karim, 'active': false}]);
    routerOf(t).go('/employees');
    await settle(t);
    expect(t.takeException(), isNull);
    await _openDetail(t, 'রহিম');
    expect(t.takeException(), isNull);
    await tapOn(t, find.byKey(const Key('staff-edit')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.byTooltip('বন্ধ করুন'));
    await t.pumpAndSettle();
    await tapOn(t, headerBack);
    await tapOn(t, find.text('বন্ধ আছে')); // folded until tapped (2026-12-29)
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await _openDetail(t, 'করিম');
    expect(t.takeException(), isNull);
  });

  group('অ্যাডমিন (ADR-0022)', () {
    void owner(Harness h) => h.http.routes['GET /api/me'] = const FakeReply(200, {'id': 'u1', 'role': 'admin', 'owner': true});

    testWidgets('the owner picks অ্যাডমিন when adding someone', (t) async {
      final h = await pumpApp(t, role: 'admin');
      owner(h);
      h.http.routes['GET /api/employees'] = const FakeReply(200, []);
      h.http.routes['POST /api/employees'] = const FakeReply(200, {'id': 'e9', 'role': 'admin'});
      routerOf(t).go('/employees');
      await settle(t);
      await tapOn(t, find.byKey(const Key('staff-add')));
      await t.pumpAndSettle();
      await tapOn(t, find.text('অ্যাডমিন'));
      await typeInto(t, find.byKey(const Key('staff-name')), 'জামাল');
      await typeInto(t, find.byKey(const Key('staff-phone')), '01733333333');
      await typeInto(t, find.byKey(const Key('staff-pin')), '1234');
      await tapOn(t, _add);
      await settle(t);
      expect(h.http.lastBody('POST /api/employees'), {'name': 'জামাল', 'phone': '01733333333', 'pin': '1234', 'role': 'admin'});
    });

    testWidgets('an admin who isn\'t the owner sees no ভূমিকা choice', (t) async {
      await _open(t);
      await tapOn(t, find.byKey(const Key('staff-add')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('staff-name')), findsOneWidget);
      expect(find.text('অ্যাডমিন'), findsNothing);
    });

    testWidgets('an admin row says অ্যাডমিন; without can_manage there is no এডিট or বন্ধ করুন', (t) async {
      await _open(t, staff: [
        {..._staff('e3', 'জামাল'), 'role': 'admin', 'can_manage': false, 'can_set_role': false},
      ]);
      expect(find.text('অ্যাডমিন'), findsOneWidget);
      await _openDetail(t, 'জামাল');
      expect(find.byKey(const Key('staff-edit')), findsNothing);
      expect(find.byKey(const Key('staff-off')), findsNothing);
    });

    testWidgets('the owner\'s এডিট sends the role last, only when it changed', (t) async {
      final h = await _open(t, staff: [
        {..._rahim, 'role': 'employee', 'can_manage': true, 'can_set_role': true},
      ]);
      owner(h);
      h.http.routes['POST /api/employees/e1/role'] = const FakeReply(200, {'role': 'admin'});
      await _openDetail(t, 'রহিম');
      await tapOn(t, find.byKey(const Key('staff-edit')));
      await t.pumpAndSettle();
      await tapOn(t, find.text('অ্যাডমিন'));
      await tapOn(t, find.byKey(const Key('staff-edit-save')));
      await settle(t);
      await t.pumpAndSettle();
      expect(h.http.lastBody('POST /api/employees/e1/role'), {'role': 'admin'});
      expect(h.http.calls('POST /api/employees/e1/name'), 0);
      expect(find.text('অ্যাডমিন'), findsOneWidget, reason: 'the page shows the tag');
    });

    testWidgets('without can_set_role the এডিট sheet has no ভূমিকা', (t) async {
      await _open(t, staff: [
        {..._rahim, 'role': 'employee', 'can_manage': true, 'can_set_role': false},
      ]);
      await _openDetail(t, 'রহিম');
      await tapOn(t, find.byKey(const Key('staff-edit')));
      await t.pumpAndSettle();
      expect(find.text('অ্যাডমিন'), findsNothing);
    });
  });
}
