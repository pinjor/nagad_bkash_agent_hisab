import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/features/employees/staff_logic.dart';
import 'package:hisab360/features/shell/app_shell.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// সেটিংস, help pages and কর্মচারী in English (ADR-0026).
const _at = '2026-12-27T10:30:00.000Z';

Future<Harness> _open(WidgetTester t, {String at = '/settings'}) async {
  final h = await pumpApp(t, lang: 'en', cache: sampleCache(pockets: {'CASH': 123400}));
  h.http.routes['GET /api/employees'] = const FakeReply(200, [
    {'id': 'e1', 'name': 'রহিম', 'phone': '01722222222', 'pin': '1111', 'active': true},
  ]);
  routerOf(t).go(at);
  await settle(t);
  return h;
}

void main() {
  tearDown(() => currentLang = Lang.bn);

  testWidgets('settings are in English', (t) async {
    await _open(t);
    expect(find.text('Language'), findsWidgets);
    expect(find.text('Theme'), findsWidgets);
    expect(find.text('Shop name'), findsWidgets);
    expect(find.text('Help centre'), findsOneWidget);
    expect(find.text('Legal and privacy'), findsOneWidget);
  });

  testWidgets('the help centre is in English', (t) async {
    await _open(t);
    await tapOn(t, find.text('Help centre'));
    await settle(t);
    expect(find.text('How do I write a new entry?'), findsOneWidget);
    expect(find.text('What if there is no internet?'), findsOneWidget);
  });

  testWidgets('the staff page is in English', (t) async {
    await _open(t, at: '/employees');
    expect(find.text('Everyone'), findsWidgets);
    expect(find.text('রহিম'), findsOneWidget);
  });

  test('a staff member\'s work is in English', () {
    currentLang = Lang.en;
    expect(activityLine(const StaffActivity(at: _at, kind: 'person', detail: 'Karim', amountPaisa: 0, phone: ''), Digits.en),
        'New person Karim · 27 Dec, 4:30 PM');
    expect(activityLine(const StaffActivity(at: _at, kind: 'loan', detail: 'lend', amountPaisa: 50000, phone: ''), Digits.en),
        'Lent ৳ 500 · 27 Dec, 4:30 PM');
    expect(activityLine(const StaffActivity(at: _at, kind: 'txn', detail: 'CASH_IN', amountPaisa: 50000, phone: '01711111111'), Digits.en),
        'Cash in ৳ 500 · 01711111111 · 27 Dec, 4:30 PM');
  });

  testWidgets('English, then Bangla, shows today\'s Bangla', (t) async {
    await _open(t);
    expect(find.text('Help centre'), findsOneWidget);
    final container = ProviderScope.containerOf(t.element(find.byType(AppShell)));
    unawaited(container.read(hisabControllerProvider.notifier).setLang(Lang.bn));
    await settle(t);
    expect(find.text('সাহায্য কেন্দ্র'), findsOneWidget);
  });
}
