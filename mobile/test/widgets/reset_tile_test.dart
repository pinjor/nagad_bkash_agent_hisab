import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/db/local_store.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// The testing-only সব ডাটা মুছুন (ADR-0024, BR-42), as the web's reset.test.tsx.
Map<String, dynamic> _me({bool owner = true, bool allowed = true}) => {
      'id': 'u1', 'shop_id': 's1', 'name': 'মালিক', 'phone': '', 'role': 'admin', 'shop_name': 'দোকান', 'pin': '',
      'last_export_at': DateTime.now().toUtc().toIso8601String(), 'owner': owner, 'reset_allowed': allowed,
    };

Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 600));
  await settle(t);
}

Future<Harness> _settings(WidgetTester t, {bool owner = true, bool allowed = true, FakeReply? reset}) async {
  final h = await pumpApp(t, size: const Size(390, 2000));
  h.http.routes['GET /api/me'] = FakeReply(200, _me(owner: owner, allowed: allowed));
  h.http.routes['POST /api/reset'] = reset ?? const FakeReply(200, {'ok': true, 'data_epoch': 1});
  await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100, phone: '01722222222'));
  routerOf(t).go('/settings');
  await _wait(t);
  return h;
}

Future<void> _openSheet(WidgetTester t) async {
  await tapOn(t, find.byKey(const Key('open-reset')));
  await t.pumpAndSettle();
}

Future<void> _submit(WidgetTester t, String word, String pin) async {
  await t.enterText(find.byKey(const Key('reset-word')), word);
  await t.enterText(find.byKey(const Key('reset-pin')), pin);
  await tapOn(t, find.byKey(const Key('reset-go')));
  await _wait(t);
}

Future<int> _entries(Harness h, WidgetTester t) async =>
    (await t.runAsync(() => LocalStore(h.db).snapshot()))!.transactions.length;

void main() {
  testWidgets('the group shows only to the owner while the server allows it', (t) async {
    await _settings(t);
    expect(find.text('রিসেট (শুধু পরীক্ষার জন্য)'), findsOneWidget);
    expect(find.byKey(const Key('open-reset')), findsOneWidget);
  });

  testWidgets('hidden when the server does not allow it', (t) async {
    await _settings(t, allowed: false);
    expect(find.text('রিসেট (শুধু পরীক্ষার জন্য)'), findsNothing);
  });

  testWidgets('hidden from an admin who is not the owner', (t) async {
    await _settings(t, owner: false);
    expect(find.byKey(const Key('open-reset')), findsNothing);
  });

  testWidgets('asks for the word রিসেট before sending anything', (t) async {
    final h = await _settings(t);
    await _openSheet(t);
    expect(find.text('সব হিসাব, খাতা, তথ্য, ছবি আর শুরুর হিসাব মুছে যাবে। কর্মচারী আর দোকানের নাম থাকবে। এটা আর ফেরত আনা যাবে না।'), findsOneWidget);
    expect(find.text('আগে ব্যাকআপ নিন'), findsOneWidget);
    await _submit(t, 'reset', '1234');
    expect(find.text('রিসেট লিখুন'), findsOneWidget);
    expect(h.http.calls('POST /api/reset'), 0);
  });

  testWidgets('posts the word and PIN, wipes this phone and says it is done', (t) async {
    final h = await _settings(t);
    expect(await _entries(h, t), 1);
    await _openSheet(t);
    await _submit(t, 'রিসেট', '১২৩৪');
    expect(h.http.lastBody('POST /api/reset'), {'pin': '1234', 'confirm': 'রিসেট'});
    expect(await _entries(h, t), 0);
    expect(find.byKey(const Key('reset-go')), findsNothing, reason: 'the sheet closed');
    expect(find.text('সব ডাটা মুছে ফেলা হয়েছে'), findsOneWidget);
  });

  testWidgets('a wrong PIN says পিন মিলেনি and keeps the data', (t) async {
    final h = await _settings(t, reset: const FakeReply(400, {'error': 'bad_pin'}));
    await _openSheet(t);
    await _submit(t, 'রিসেট', '9999');
    expect(find.text('পিন মিলেনি'), findsOneWidget);
    expect(await _entries(h, t), 1);
  });

  testWidgets('offline needs the internet and sends nothing', (t) async {
    final h = await _settings(t);
    await _openSheet(t);
    h.setOnline(false);
    await _wait(t);
    await _submit(t, 'রিসেট', '1234');
    expect(find.text('রিসেট করতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(h.http.calls('POST /api/reset'), 0);
  });

  testWidgets('another refusal says রিসেট হয়নি', (t) async {
    await _settings(t, reset: const FakeReply(403, {'error': 'reset_off'}));
    await _openSheet(t);
    await _submit(t, 'রিসেট', '1234');
    expect(find.text('রিসেট হয়নি'), findsOneWidget);
  });
}
