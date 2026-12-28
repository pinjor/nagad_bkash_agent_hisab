import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/backup.dart';
import 'package:hisab360/core/dates.dart' show daysBefore;
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/money.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// The owner's backup file (ADR-0020), as the web's backup.test.tsx.
const _day = Duration(days: 1);
final _file = Uint8List.fromList([0x50, 0x4b, 3, 4]);

Map<String, dynamic> _me(String? last, {String role = 'admin'}) =>
    {'id': 'u1', 'shop_id': 's1', 'name': 'মালিক', 'phone': '', 'role': role, 'shop_name': 'দোকান', 'pin': '', 'last_export_at': last};

class _Shared {
  final files = <(String, Uint8List)>[];
  Future<void> call(String name, Uint8List bytes) async => files.add((name, bytes));
}

Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 600));
  await settle(t);
}

Future<(Harness, _Shared)> _settings(WidgetTester t, {String role = 'admin', bool online = true, String? last, FakeReply? export}) async {
  final shared = _Shared();
  final h = await pumpApp(t, role: role, online: online, size: const Size(390, 1600), cache: sampleCache(pockets: {'CASH': 100000}), overrides: [backupShareProvider.overrideWithValue(shared.call)]);
  h.http.routes['GET /api/me'] = FakeReply(200, _me(last, role: role));
  h.http.routes['GET /api/export'] = export ?? FakeReply(200, _file);
  routerOf(t).go('/settings');
  await _wait(t);
  return (h, shared);
}

int _exports(Harness h) => h.http.calls('GET /api/export');

void main() {
  test('backupDue and backupNote match the web', () {
    final now = DateTime.utc(2026, 12, 27, 6);
    expect(backupDue(null, now: now), 'never');
    expect(backupDue(now.subtract(_day * 8).toIso8601String(), now: now), 'old');
    expect(backupDue(now.subtract(_day * 2).toIso8601String(), now: now), isNull);
    expect(backupNote(null), 'এখনো ব্যাকআপ নেওয়া হয়নি');
    expect(backupNote('2026-12-27T04:30:00.000Z'), startsWith('শেষ ব্যাকআপ: '));
  });

  testWidgets('ডাউনলোড করুন syncs, hands the file to the share sheet, shows when', (t) async {
    final (h, shared) = await _settings(t);
    expect(find.text('ডাটা ব্যাকআপ'), findsOneWidget);
    expect(find.text('এখনো ব্যাকআপ নেওয়া হয়নি'), findsOneWidget);
    await tapOn(t, find.byKey(const Key('backup-download')));
    await _wait(t);
    expect(_exports(h), 1);
    expect(shared.files.single.$1, 'hisab-backup-${dhakaToday()}.xlsx');
    expect(shared.files.single.$2, _file);
    expect(find.text('ব্যাকআপ ফাইল তৈরি হয়েছে'), findsOneWidget);
    expect(find.textContaining('শেষ ব্যাকআপ: '), findsOneWidget);
  });

  testWidgets('rows still on this phone: says they are missing, still shares', (t) async {
    final shared = _Shared();
    final h = await pumpApp(t, size: const Size(390, 1600), overrides: [backupShareProvider.overrideWithValue(shared.call)]);
    h.http.routes['GET /api/export'] = FakeReply(200, _file);
    await t.runAsync(() => LocalStore(h.db).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100, phone: '01722222222'));
    routerOf(t).go('/settings');
    await _wait(t);
    await tapOn(t, find.byKey(const Key('backup-download')));
    await _wait(t);
    expect(find.text('এই ফোনের কিছু হিসাব এখনো পাঠানো হয়নি, সেগুলো এই ফাইলে নেই'), findsOneWidget);
    expect(shared.files, hasLength(1));
  });

  testWidgets('offline asks for internet and sends nothing', (t) async {
    final (h, shared) = await _settings(t, online: false);
    await tapOn(t, find.byKey(const Key('backup-download')));
    await _wait(t);
    expect(find.text('ব্যাকআপ নিতে ইন্টারনেট লাগবে'), findsOneWidget);
    expect(_exports(h), 0);
    expect(shared.files, isEmpty);
  });

  testWidgets('a server error says it failed', (t) async {
    final (_, shared) = await _settings(t, export: const FakeReply(500, {'error': 'server'}));
    await tapOn(t, find.byKey(const Key('backup-download')));
    await _wait(t);
    expect(find.text('ব্যাকআপ নেওয়া যায়নি'), findsOneWidget);
    expect(shared.files, isEmpty);
  });

  testWidgets('staff see no backup row', (t) async {
    await _settings(t, role: 'employee');
    expect(find.text('ডাটা ব্যাকআপ'), findsNothing);
  });

  testWidgets('home reminds the owner when never taken, and ব্যাকআপ নিন opens সেটিংস', (t) async {
    final h = await pumpApp(t, size: const Size(390, 1600));
    h.http.routes['GET /api/me'] = FakeReply(200, _me(null));
    routerOf(t).go('/settings');
    await _wait(t);
    routerOf(t).go('/');
    await _wait(t);
    expect(find.text('এখনো ডাটা ব্যাকআপ নেওয়া হয়নি'), findsOneWidget);
    await tapOn(t, find.text('ব্যাকআপ নিন'));
    await _wait(t);
    expect(find.text('ডাটা ব্যাকআপ'), findsOneWidget);
  });

  testWidgets('home says when it is over 7 days old; not when recent; not for staff', (t) async {
    final h = await pumpApp(t, size: const Size(390, 1600));
    h.http.routes['GET /api/me'] = FakeReply(200, _me(DateTime.now().toUtc().subtract(_day * 8).toIso8601String()));
    routerOf(t).go('/settings');
    await _wait(t);
    routerOf(t).go('/');
    await _wait(t);
    expect(find.text('৭ দিনের বেশি ডাটা ব্যাকআপ নেওয়া হয়নি'), findsOneWidget);
  });

  testWidgets('no reminder after a recent backup or for staff', (t) async {
    await pumpApp(t, size: const Size(390, 1600));
    await _wait(t);
    expect(find.textContaining('ডাটা ব্যাকআপ নেওয়া হয়নি'), findsNothing);
  });

  testWidgets('staff home has no reminder', (t) async {
    final h = await pumpApp(t, role: 'employee', size: const Size(390, 1600));
    h.http.routes['GET /api/me'] = FakeReply(200, _me(null, role: 'employee'));
    await _wait(t);
    expect(find.textContaining('ব্যাকআপ'), findsNothing);
  });

  group('a chosen period (ADR-0023)', () {
    test('backupWindow turns each choice into Dhaka days, as the web', () {
      expect(backupWindow('all', '2026-12-28'), isNull);
      expect(backupWindow('7', '2026-12-28'), (from: '2026-12-22', to: '2026-12-28'));
      expect(backupWindow('30', '2026-12-28'), (from: '2026-11-29', to: '2026-12-28'));
      expect(backupWindow('pick', '2026-12-28', pick: (from: '2026-12-01', to: '2026-12-05')), (from: '2026-12-01', to: '2026-12-05'));
      expect(() => backupWindow('pick', '2026-12-28', pick: (from: '2026-12-06', to: '2026-12-05')), throwsA(backupBadRange));
      expect(() => backupWindow('pick', '2026-12-28', pick: (from: '', to: '2026-12-05')), throwsA(backupBadRange));
      expect(backupFileName((from: '2026-12-01', to: '2026-12-05'), '2026-12-28'), 'hisab-backup-2026-12-01-to-2026-12-05.xlsx');
      expect(backupFileName(null, '2026-12-28'), 'hisab-backup-2026-12-28.xlsx');
    });

    testWidgets('৭ দিন shares that week and leaves শেষ ব্যাকআপ alone', (t) async {
      final (h, shared) = await _settings(t);
      expect(t.widget<ChoiceChip>(find.byKey(const Key('backup-all'))).selected, isTrue);
      await tapOn(t, find.byKey(const Key('backup-7')));
      await tapOn(t, find.byKey(const Key('backup-download')));
      await _wait(t);
      final today = dhakaToday();
      final week = backupWindow('7', today)!;
      expect(h.http.requests.lastWhere((r) => r.path == '/api/export').queryParameters, {'from': week.from, 'to': week.to});
      expect(shared.files.single.$1, 'hisab-backup-${week.from}-to-${week.to}.xlsx');
      expect(find.text('ব্যাকআপ ফাইল তৈরি হয়েছে'), findsOneWidget);
      expect(find.text('এখনো ব্যাকআপ নেওয়া হয়নি'), findsOneWidget);
    });

    testWidgets('তারিখ বাছুন shows শুরু and শেষ, a week back by default', (t) async {
      final (h, shared) = await _settings(t);
      await tapOn(t, find.byKey(const Key('backup-pick')));
      expect(find.text('শুরু'), findsOneWidget);
      expect(find.text('শেষ'), findsOneWidget);
      await tapOn(t, find.byKey(const Key('backup-download')));
      await _wait(t);
      final today = dhakaToday();
      expect(h.http.requests.lastWhere((r) => r.path == '/api/export').queryParameters, {'from': daysBefore(today, 6), 'to': today});
      expect(shared.files, hasLength(1));
    });
  });
}
