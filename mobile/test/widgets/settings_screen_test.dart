import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/widgets/keypad.dart';
import 'package:hisab360/features/auth/login_screen.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

Future<Harness> _open(WidgetTester t, {String role = 'admin', bool online = true, void Function(Harness)? routes}) async {
  final h = await pumpApp(t, role: role, online: online, cache: sampleCache(pockets: {'CASH': 123400}));
  h.http.routes['GET /api/employees'] = const FakeReply(200, [
    {'id': 'e1', 'name': 'রহিম', 'phone': '01722222222', 'pin': '1111', 'active': true},
    {'id': 'e2', 'name': 'করিম', 'phone': '01733333333', 'pin': '2222', 'active': true},
  ]);
  routes?.call(h);
  routerOf(t).go('/settings');
  await settle(t);
  return h;
}

Finder _key(String label) => find.descendant(of: find.byType(Keypad), matching: find.text(label));

Future<void> _typePin(WidgetTester t, String digits) async {
  for (final d in digits.split('')) {
    await tapOn(t, _key(d));
  }
}

final _ok = find.widgetWithText(FilledButton, 'ঠিক আছে');

/// Opens প্রোফাইল সেটিংস from the list.
Future<void> _profile(WidgetTester t) async {
  await tapOn(t, find.byKey(const Key('open-profile')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('the বাংলা/English switch is labelled ভাষা', (t) async {
    await _open(t);
    expect(find.text('ভাষা'), findsOneWidget);
    expect(find.text('সংখ্যা'), findsNothing);
  });

  testWidgets('profile shows phone and masked PIN from /api/me; eye reveals', (t) async {
    await _open(t);
    expect(find.text('মালিক'), findsWidgets);
    expect(find.text('01711111111'), findsOneWidget); // the list header
    await _profile(t);
    expect(find.text('01711111111'), findsOneWidget);
    expect(find.text('••••'), findsOneWidget);
    expect(find.text('1234'), findsNothing);
    await tapOn(t, find.byTooltip('পিন দেখুন'));
    expect(find.text('1234'), findsOneWidget);
    await tapOn(t, find.byTooltip('পিন লুকান'));
    expect(find.text('••••'), findsOneWidget);
  });

  testWidgets('owner edits name; name_taken message; session and settings updated', (t) async {
    final h = await _open(t);
    await _profile(t);
    h.http.routes['POST /api/me/name'] = const FakeReply(409, {'error': 'name_taken'});
    await tapOn(t, find.byTooltip('নাম বদলান'));
    final field = find.byKey(const Key('profile-name'));
    await typeInto(t, field, '   ');
    await tapOn(t, find.byTooltip('নাম সেভ'));
    await settle(t);
    expect(h.http.calls('POST /api/me/name'), 0);
    await typeInto(t, field, 'লিটন');
    await tapOn(t, find.byTooltip('নাম সেভ'));
    await settle(t);
    expect(find.text('এই নাম আছে'), findsOneWidget);
    h.http.routes['POST /api/me/name'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, find.byTooltip('নাম সেভ'));
    await settle(t);
    expect(find.text('নাম সেভ হয়নি'), findsOneWidget);
    h.http.routes['POST /api/me/name'] = const FakeReply(200, {'name': 'লিটন'});
    await tapOn(t, find.byTooltip('নাম সেভ'));
    await settle(t);
    expect(h.http.lastBody('POST /api/me/name'), {'name': 'লিটন'});
    expect(find.text('নাম সেভ হয়নি'), findsNothing);
    expect(find.text('লিটন'), findsWidgets);
    final store = LocalStore(h.db);
    final session = await t.runAsync(store.session);
    final settings = await t.runAsync(store.settings);
    expect(session!.name, 'লিটন');
    expect(settings!.ownerName, 'লিটন');
  });

  testWidgets('owner phone validation and phone_taken', (t) async {
    final h = await _open(t);
    await _profile(t);
    await tapOn(t, find.byTooltip('ফোন বদলান'));
    final field = find.byKey(const Key('profile-phone'));
    await typeInto(t, field, '0171');
    await tapOn(t, find.byTooltip('ফোন সেভ'));
    await settle(t);
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
    expect(h.http.calls('POST /api/me/phone'), 0);
    h.http.routes['POST /api/me/phone'] = const FakeReply(409, {'error': 'phone_taken'});
    await typeInto(t, field, '০১৭২২২২২২২২');
    await tapOn(t, find.byTooltip('ফোন সেভ'));
    await settle(t);
    expect(h.http.lastBody('POST /api/me/phone'), {'phone': '01722222222'});
    expect(find.text('এই ফোন আছে'), findsOneWidget);
    h.http.routes['POST /api/me/phone'] = const FakeReply(200, {'phone': '01722222222'});
    await tapOn(t, find.byTooltip('ফোন সেভ'));
    await settle(t);
    expect(find.text('01722222222'), findsOneWidget);
    expect(find.text('এই ফোন আছে'), findsNothing);
    expect(field, findsNothing);
  });

  testWidgets('staff sees no edit buttons but can reset PIN', (t) async {
    final h = await _open(t, role: 'employee');
    expect(find.byTooltip('নাম বদলান'), findsNothing);
    expect(find.byTooltip('ফোন বদলান'), findsNothing);
    expect(find.byKey(const Key('shop-edit')), findsNothing);
    expect(find.text('সব কর্মচারী'), findsNothing);
    expect(h.http.calls('GET /api/employees'), 0);
    await _profile(t);
    expect(find.byTooltip('নাম বদলান'), findsNothing);
    expect(find.byTooltip('ফোন বদলান'), findsNothing);
    await tapOn(t, find.text('রিসেট'));
    await t.pumpAndSettle();
    expect(find.text('আগের পিন দিন'), findsOneWidget);
  });

  testWidgets('PIN reset three steps, mismatch, bad_pin restarts, success', (t) async {
    final h = await _open(t);
    await _profile(t);
    await tapOn(t, find.text('রিসেট'));
    await t.pumpAndSettle();
    expect(find.text('আগের পিন দিন'), findsOneWidget);
    expect(t.widget<FilledButton>(_ok).onPressed, isNull);
    await _typePin(t, '১২৩৪');
    await tapOn(t, _ok);
    expect(find.text('নতুন পিন দিন'), findsOneWidget);
    await _typePin(t, '৫৬৭৮');
    await tapOn(t, _ok);
    expect(find.text('আবার পিন দিন'), findsOneWidget);
    await _typePin(t, '৫৬৭৯');
    await tapOn(t, _ok);
    expect(find.text('পিন মেলেনি'), findsOneWidget);
    expect(find.text('আবার পিন দিন'), findsOneWidget);
    expect(h.http.calls('POST /api/pin'), 0);

    h.http.routes['POST /api/pin'] = const FakeReply(400, {'error': 'bad_pin'});
    await _typePin(t, '৫৬৭৮');
    await tapOn(t, _ok);
    await settle(t);
    expect(h.http.lastBody('POST /api/pin'), {'current': '1234', 'next': '5678'});
    expect(find.text('আগের পিন মিলেনি'), findsOneWidget);
    expect(find.text('আগের পিন দিন'), findsOneWidget);

    h.http.routes['POST /api/pin'] = const FakeReply(500, {'error': 'x'});
    for (final pin in ['১২৩৪', '৪৩২১', '৪৩২১']) {
      await _typePin(t, pin);
      await tapOn(t, _ok);
    }
    await settle(t);
    expect(find.text('পিন সেভ হয়নি। আবার চেষ্টা করুন।'), findsOneWidget);
    expect(find.text('আগের পিন দিন'), findsOneWidget);

    h.http.routes['POST /api/pin'] = const FakeReply(200, {'ok': true});
    for (final pin in ['১২৩৪', '৪৩২১', '৪৩২১']) {
      await _typePin(t, pin);
      await tapOn(t, _ok);
    }
    await settle(t);
    await t.pumpAndSettle();
    expect(find.text('আগের পিন দিন'), findsNothing);
    await tapOn(t, find.byTooltip('পিন দেখুন'));
    expect(find.text('4321'), findsOneWidget);
  });

  testWidgets('shop rename updates header', (t) async {
    final h = await _open(t);
    expect(find.text('রহিম স্টোর'), findsOneWidget);
    h.http.routes['PATCH /api/shop'] = const FakeReply(500, {'error': 'x'});
    await tapOn(t, find.byKey(const Key('shop-edit')));
    await typeInto(t, find.byKey(const Key('shop-name')), '  লিটন এন্টারপ্রাইজ ');
    await tapOn(t, find.byKey(const Key('shop-edit')));
    await settle(t);
    expect(find.text('নাম সেভ হয়নি'), findsOneWidget);
    h.http.routes['PATCH /api/shop'] = const FakeReply(200, {'shop_name': 'লিটন এন্টারপ্রাইজ'});
    await tapOn(t, find.byKey(const Key('shop-edit')));
    await settle(t);
    expect(h.http.lastBody('PATCH /api/shop'), {'name': 'লিটন এন্টারপ্রাইজ'});
    expect(find.text('লিটন এন্টারপ্রাইজ'), findsOneWidget);
    expect(find.text('নাম সেভ হয়নি'), findsNothing);
    final store = LocalStore(h.db);
    expect((await t.runAsync(store.settings))!.shopName, 'লিটন এন্টারপ্রাইজ');
    expect((await t.runAsync(store.session))!.shopName, 'লিটন এন্টারপ্রাইজ');
  });

  testWidgets('English digits switch home amounts and stay after restart', (t) async {
    final h = await _open(t);
    expect(find.text('০ জন'), findsNothing);
    await tapOn(t, find.text('বাংলা (ইংরেজি সংখ্যা)'));
    await settle(t);
    expect(find.text('2 জন'), findsOneWidget);
    expect((await t.runAsync(LocalStore(h.db).settings))!.digits, 'en');
    routerOf(t).go('/');
    await settle(t);
    await tapOn(t, find.byKey(const Key('balance-peek'))); // হোম hides money until tapped
    await t.pumpAndSettle();
    expect(find.textContaining('1,234'), findsWidgets);
    routerOf(t).go('/settings');
    await settle(t);
    await tapOn(t, find.text('বাংলা'));
    await settle(t);
    expect(find.text('২ জন'), findsOneWidget);
  });

  testWidgets('staff count and link for owner only', (t) async {
    await _open(t);
    expect(find.text('সব কর্মচারী'), findsOneWidget);
    expect(find.text('২ জন'), findsOneWidget);
    await tapOn(t, find.byKey(const Key('open-employees')));
    await settle(t);
    expect(routerOf(t).state.uri.path, '/employees');
  });

  testWidgets('offline: edits fail with the web messages and change nothing', (t) async {
    final h = await _open(t, online: false, routes: (h) {
      for (final r in ['POST /api/me/name', 'POST /api/me/phone', 'POST /api/pin', 'PATCH /api/shop']) {
        h.http.routes[r] = null;
      }
    });
    expect(h.http.calls('GET /api/me'), 0);
    expect(h.http.calls('GET /api/employees'), 0);
    expect(find.text('ফোন নেই'), findsOneWidget);
    expect(find.text('২ জন'), findsNothing);
    await _profile(t);
    await tapOn(t, find.byTooltip('নাম বদলান'));
    await typeInto(t, find.byKey(const Key('profile-name')), 'লিটন');
    await tapOn(t, find.byTooltip('নাম সেভ'));
    await settle(t);
    expect(find.text('নাম সেভ হয়নি'), findsOneWidget);
    expect((await t.runAsync(LocalStore(h.db).session))!.name, 'মালিক');
    await tapOn(t, headerBack);
    await t.pumpAndSettle();
    await tapOn(t, find.byKey(const Key('shop-edit')));
    await typeInto(t, find.byKey(const Key('shop-name')), 'নতুন');
    await tapOn(t, find.byKey(const Key('shop-edit')));
    await settle(t);
    expect((await t.runAsync(LocalStore(h.db).settings))!.shopName, 'রহিম স্টোর');
    await _profile(t);
    await tapOn(t, find.byTooltip('ফোন বদলান'));
    await typeInto(t, find.byKey(const Key('profile-phone')), '01722222222');
    await tapOn(t, find.byTooltip('ফোন সেভ'));
    await settle(t);
    expect(find.text('ফোন সেভ হয়নি'), findsOneWidget);
  });

  testWidgets('logout asks first; থাক keeps you in; লগ আউট returns to login', (t) async {
    final h = await _open(t);
    await tapOn(t, find.byKey(const Key('logout')));
    await t.pumpAndSettle();
    expect(find.text('লগ আউট করবেন?'), findsOneWidget);
    await tapOn(t, find.text('থাক'));
    await t.pumpAndSettle();
    expect(h.http.calls('POST /api/logout'), 0);
    await tapOn(t, find.byKey(const Key('logout')));
    await t.pumpAndSettle();
    await tapOn(t, find.byKey(const Key('logout-confirm')));
    await settle(t);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(h.http.calls('POST /api/logout'), 1);
    expect(await t.runAsync(LocalStore(h.db).session), isNull);
  });

  testWidgets('no overflow at 320 wide', (t) async {
    await pumpApp(t, size: const Size(320, 700), digits: Digits.bn);
    routerOf(t).go('/settings');
    await settle(t);
    expect(t.takeException(), isNull);
    for (final page in ['open-profile', 'open-help', 'open-legal']) {
      await tapOn(t, find.byKey(Key(page)));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: page);
      await tapOn(t, headerBack);
      await t.pumpAndSettle();
    }
  });

  testWidgets('list shows the sections in order and opens each page with a back arrow', (t) async {
    await _open(t);
    for (final label in ['ব্যক্তিগত', 'প্রোফাইল সেটিংস', 'নোটিফিকেশন', 'শীঘ্রই আসছে', 'দোকান', 'সহায়তা', 'সাহায্য কেন্দ্র', 'আইন ও গোপনীয়তা', 'লগ আউট']) {
      await t.scrollUntilVisible(find.text(label).first, 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(label), findsWidgets, reason: label);
    }
    await tapOn(t, find.byKey(const Key('open-help')));
    await t.pumpAndSettle();
    expect(find.text('সাহায্য কেন্দ্র'), findsOneWidget); // header title
    await tapOn(t, find.text('ইন্টারনেট না থাকলে কী হবে?'));
    await t.pumpAndSettle();
    expect(find.textContaining('হিসাব ফোনে জমা থাকে'), findsOneWidget);
    await tapOn(t, headerBack);
    await t.pumpAndSettle();
    await tapOn(t, find.byKey(const Key('open-legal')));
    await t.pumpAndSettle();
    expect(find.text('গোপনীয়তা নীতি'), findsOneWidget);
    expect(find.text('hisab.apptriangle.com/privacy.html'), findsOneWidget);
    await tapOn(t, headerBack);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('open-profile')), findsOneWidget);
  });

  testWidgets('staff list has no employees row and shows the কর্মচারী role', (t) async {
    await _open(t, role: 'employee');
    expect(find.byKey(const Key('open-employees')), findsNothing);
    expect(find.text('কর্মচারী'), findsWidgets);
  });

  testWidgets('an admin who isn\'t the owner is labelled অ্যাডমিন (ADR-0022)', (t) async {
    await _open(t, routes: (h) => h.http.routes['GET /api/me'] = const FakeReply(200, {'id': 'u2', 'name': 'জামাল', 'phone': '01733333333', 'role': 'admin', 'shop_name': 'রহিম স্টোর', 'pin': '', 'owner': false}));
    expect(find.text('অ্যাডমিন'), findsOneWidget);
    expect(find.text('মালিক'), findsOneWidget, reason: 'only the test session\'s name, not the badge');
  });
}
