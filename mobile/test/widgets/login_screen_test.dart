import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/app.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/providers.dart';
import 'package:hisab360/features/auth/login_screen.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';

class OnlineOnly extends HisabController {
  OnlineOnly(this.online);
  final bool online;
  @override
  HisabState build() => HisabState.initial.copyWith(ready: true, online: online);
  @override
  Future<void> syncNow() async {}
}

const loginOk = FakeReply(200, {
  'token': 'tok-new',
  'role': 'admin',
  'user_id': 'u1',
  'shop_id': 's1',
  'name': 'মালিক',
  'shop_name': 'রহিম স্টোর',
});

Future<Harness> pumpLogin(WidgetTester t, {bool online = true, FakeReply? reply, void Function()? onLoggedIn}) async {
  final h = Harness(online: online);
  h.http.routes['POST /api/login'] = reply ?? loginOk;
  await t.pumpWidget(ProviderScope(
    overrides: [...h.overrides, hisabControllerProvider.overrideWith(() => OnlineOnly(online))],
    child: MaterialApp(home: LoginScreen(onLoggedIn: onLoggedIn)),
  ));
  await t.pump();
  return h;
}

Future<void> typeKeys(WidgetTester t, String bangla) async {
  for (final ch in bangla.split('')) {
    await t.tap(find.descendant(of: find.byKey(const Key('login-keypad')), matching: find.text(ch)));
    await t.pump();
  }
}

/// Lets real async work (drift) and fake-clock work (dio) both progress, ~5 ms of fake time.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 1));
  }
}

void main() {
  testWidgets('shows the web copy', (t) async {
    final h = await pumpLogin(t);
    for (final text in ['আমার হিসাব', 'ফোন নম্বর লিখুন, তারপর পিন', 'যেমন ০১৭১১০০০০০০', '৪ সংখ্যার পিন', 'ঢুকুন']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await t.runAsync(h.close);
  });

  testWidgets('11 phone digits moves to pin pad', (t) async {
    final h = await pumpLogin(t);
    await typeKeys(t, '০১৭১১১১১১১');
    expect(find.byKey(const Key('pad-phone')), findsOneWidget);
    await typeKeys(t, '১');
    expect(find.text('01711111111'), findsOneWidget);
    expect(find.byKey(const Key('pad-pin')), findsOneWidget);
    await t.runAsync(h.close);
  });

  testWidgets('4th pin digit submits once', (t) async {
    final h = await pumpLogin(t, reply: const FakeReply(401, {'error': 'bad_login'}));
    await typeKeys(t, '০১৭১১১১১১১১');
    await typeKeys(t, '১২৩');
    expect(h.http.calls('POST /api/login'), 0);
    await typeKeys(t, '৪');
    await settle(t);
    expect(h.http.calls('POST /api/login'), 1);
    expect(h.http.lastBody('POST /api/login'), {'phone': '01711111111', 'pin': '1234'});
    await t.pump(const Duration(milliseconds: 700));
    await t.runAsync(h.close);
  });

  testWidgets('401 shows পিন মিলেনি and clears pin after 650ms', (t) async {
    final h = await pumpLogin(t, reply: const FakeReply(401, {'error': 'bad_login'}));
    await typeKeys(t, '০১৭১১১১১১১১');
    await typeKeys(t, '১২৩৪');
    await settle(t);
    expect(find.text('পিন মিলেনি'), findsOneWidget);
    expect(find.text('৪ সংখ্যার পিন'), findsNothing);
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('৪ সংখ্যার পিন'), findsNothing);
    await t.pump(const Duration(milliseconds: 60));
    expect(find.text('৪ সংখ্যার পিন'), findsOneWidget);
    await t.runAsync(h.close);
  });

  testWidgets('other failures show the generic error', (t) async {
    final h = await pumpLogin(t, reply: const FakeReply(500, {'error': 'server'}));
    await typeKeys(t, '০১৭১১১১১১১১');
    await typeKeys(t, '১২৩৪');
    await settle(t);
    expect(find.text('সেভ হয়নি। আবার চেষ্টা করুন।'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 700));
    await t.runAsync(h.close);
  });

  testWidgets('a pin before a valid phone asks for the phone', (t) async {
    final h = await pumpLogin(t);
    await t.tap(find.byKey(const Key('pin-box')));
    await t.pump();
    await typeKeys(t, '১২৩৪');
    expect(find.text('আগে ফোন নম্বর লিখুন'), findsOneWidget);
    expect(h.http.calls('POST /api/login'), 0);
    await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.byKey(const Key('phone-box')));
    await t.pump();
    await typeKeys(t, '০২১');
    await t.tap(find.byKey(const Key('pin-box')));
    await t.pump();
    await typeKeys(t, '১২৩৪');
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 700));
    await t.runAsync(h.close);
  });

  testWidgets('offline shows ঢুকতে ইন্টারনেট লাগবে and does not call api', (t) async {
    final h = await pumpLogin(t, online: false);
    await typeKeys(t, '০১৭১১১১১১১১');
    await typeKeys(t, '১২৩৪');
    await settle(t);
    expect(find.text('ঢুকতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(h.http.calls('POST /api/login'), 0);
    await t.pump(const Duration(milliseconds: 700));
    await t.runAsync(h.close);
  });

  testWidgets('success saves session, token and settings', (t) async {
    var loggedIn = 0;
    final h = await pumpLogin(t, onLoggedIn: () => loggedIn++);
    await typeKeys(t, '০১৭১১১১১১১১');
    await typeKeys(t, '১২৩৪');
    await settle(t);
    final store = ProviderScope.containerOf(t.element(find.byType(LoginScreen))).read(localStoreProvider);
    await t.runAsync(() async {
      final session = await store.session();
      expect(session?.name, 'মালিক');
      expect(session?.role, 'admin');
      expect(session?.shopName, 'রহিম স্টোর');
      expect(session?.deviceId, hasLength(36));
      final settings = await store.settings();
      expect(settings.shopName, 'রহিম স্টোর');
      expect(settings.shopId, 's1');
      expect(settings.ownerName, 'মালিক');
      expect(await h.tokens.read(), 'tok-new');
    });
    expect(loggedIn, 1);
    await t.runAsync(h.close);
  });

  testWidgets('success shows the shell', (t) async {
    final h = Harness();
    h.http.routes['POST /api/login'] = loginOk;
    h.http.routes['GET /api/balances'] = const FakeReply(200, {
      'pockets': {'CASH': 0},
      'lend_open': 0,
      'borrow_open': 0,
      'lend_count': 0,
      'borrow_count': 0,
      'configured': false,
    });
    h.http.routes['GET /api/today'] =
        const FakeReply(200, {'sale_paisa': 0, 'cash_out_paisa': 0, 'lend_paisa': 0, 'borrow_paisa': 0, 'txn_count': 0});
    h.http.routes['GET /api/people'] = const FakeReply(200, []);
    h.http.routes['GET /api/loans'] = const FakeReply(200, []);
    await t.pumpWidget(ProviderScope(overrides: h.overrides, child: const HisabApp(gate: false)));
    await settle(t);
    expect(find.byType(LoginScreen), findsOneWidget);
    await typeKeys(t, '০১৭১১১১১১১১');
    await typeKeys(t, '১২৩৪');
    await settle(t);
    await settle(t);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('আজকের হিসাব'), findsOneWidget);
    expect(find.text('মালিক'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.runAsync(h.close);
  });
}
