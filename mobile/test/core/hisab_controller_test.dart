import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/providers.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';

const session = SessionRow(
  id: 'main',
  role: 'admin',
  userId: 'u1',
  shopId: 's1',
  name: 'মালিক',
  phone: '01711111111',
  shopName: 'দোকান',
  deviceId: 'dev-1',
);

Map<String, dynamic> emptyAccepted() => {
      'accepted': {'transactions': [], 'legs': [], 'people': [], 'loans': [], 'loan_events': []},
      'rejected': [],
    };

void serverRoutes(FakeHttp http, {int cash = 1000}) {
  http.routes['GET /api/balances'] = FakeReply(200, {
    'pockets': {'CASH': cash},
    'lend_open': 0,
    'borrow_open': 0,
    'lend_count': 0,
    'borrow_count': 0,
    'configured': true,
  });
  http.routes['GET /api/today'] =
      const FakeReply(200, {'sale_paisa': 0, 'cash_out_paisa': 0, 'lend_paisa': 0, 'borrow_paisa': 0, 'txn_count': 0});
  http.routes['GET /api/people'] = const FakeReply(200, []);
  http.routes['GET /api/loans'] = const FakeReply(200, []);
}

void main() {
  late Harness h;
  late ProviderContainer c;

  Future<void> start({bool online = true, bool loggedIn = true}) async {
    h = Harness(online: online);
    if (loggedIn) {
      await h.tokens.write('tok');
      await h.db.into(h.db.session).insert(session);
    }
    c = ProviderContainer(overrides: h.overrides);
    c.listen(hisabControllerProvider, (_, _) {}, fireImmediately: true);
    await eventually(() => c.read(hisabControllerProvider).ready);
  }

  tearDown(() async {
    c.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50)); // let in-flight reads finish
    await h.close();
  });

  test('offline syncNow sets serverOk=false and keeps pending', () async {
    await start(online: false);
    await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    await c.read(hisabControllerProvider.notifier).syncNow();
    final s = c.read(hisabControllerProvider);
    expect(s.online, isFalse);
    expect(s.serverOk, isFalse);
    expect(s.pending, 1);
    expect(h.http.requests, isEmpty);
  });

  test('pendingPhotos counts queued photos apart from pending', () async {
    await start(online: false);
    await c.read(localStoreProvider).queuePhotos('01711111111', [
      (kind: 'nid', bytes: Uint8List.fromList([1]), contentType: 'image/jpeg'),
      (kind: 'photo', bytes: Uint8List.fromList([2]), contentType: 'image/jpeg'),
    ]);
    await eventually(() => c.read(hisabControllerProvider).pendingPhotos == 2);
    expect(c.read(hisabControllerProvider).pending, 0);
  });

  test('online syncNow syncs then refreshes', () async {
    await start();
    serverRoutes(h.http, cash: 5000);
    final id = await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    final leg = (await c.read(localStoreProvider).snapshot()).legs.single.id;
    h.http.routes['POST /api/sync'] = FakeReply(200, {
      ...emptyAccepted(),
      'accepted': {'transactions': [id], 'legs': [leg], 'people': [], 'loans': [], 'loan_events': []},
    });
    await c.read(hisabControllerProvider.notifier).syncNow();
    await eventually(() => c.read(hisabControllerProvider).view.totals['CASH'] == 5000);
    final s = c.read(hisabControllerProvider);
    expect(h.http.calls('POST /api/sync'), greaterThanOrEqualTo(1));
    expect(h.http.calls('GET /api/balances'), greaterThanOrEqualTo(1));
    expect(s.serverOk, isTrue);
    expect(s.pending, 0);
    expect(s.configured, isTrue);
  });

  test('a server error sets serverOk=false and keeps pending', () async {
    await start();
    await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    h.http.routes['POST /api/sync'] = const FakeReply(500, {'error': 'server'});
    await c.read(hisabControllerProvider.notifier).syncNow();
    final s = c.read(hisabControllerProvider);
    expect(s.serverOk, isFalse);
    expect(s.pending, 1);
  });

  test('15s timer triggers sync while online', () async {
    await start();
    serverRoutes(h.http);
    h.http.routes['POST /api/sync'] = FakeReply(200, emptyAccepted());
    await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    final before = h.http.calls('POST /api/sync');
    h.ticks.add(null);
    await eventually(() => h.http.calls('POST /api/sync') > before);
    expect(syncInterval, const Duration(seconds: 15));
  });

  test('timer does nothing while offline', () async {
    await start(online: false);
    await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    h.ticks.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(h.http.calls('POST /api/sync'), 0);
  });

  test('coming online triggers a sync', () async {
    await start(online: false);
    serverRoutes(h.http);
    h.http.routes['POST /api/sync'] = FakeReply(200, emptyAccepted());
    await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    h.setOnline(true);
    await eventually(() => h.http.calls('POST /api/sync') > 0);
    await eventually(() => c.read(hisabControllerProvider).online);
  });

  test('view adds local CASH_IN to cached CASH', () async {
    await start(online: false);
    await c.read(localStoreProvider).updateSettings(SettingsCompanion(
      cacheJson: Value(jsonEncode({
        'pockets': {'CASH': 1000},
        'today': {'sale_paisa': 0, 'cash_out_paisa': 0, 'lend_paisa': 0, 'borrow_paisa': 0, 'txn_count': 0},
        'lend_open': 0,
        'borrow_open': 0,
        'lend_count': 0,
        'borrow_count': 0,
        'configured': true,
        'people': [],
        'loans': [],
      })),
    ));
    await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 500);
    await eventually(() => c.read(hisabControllerProvider).view.totals['CASH'] == 1500);
    final s = c.read(hisabControllerProvider);
    expect(s.view.today.salePaisa, 500);
    expect(s.configured, isTrue);
    expect(s.pending, 1);
  });

  test('state carries session name, role and shop name', () async {
    await start(online: false);
    final s = c.read(hisabControllerProvider);
    expect(s.authed, isTrue);
    expect(s.role, 'admin');
    expect(s.userName, 'মালিক');
    expect(s.shopName, 'দোকান');
  });

  test('logged out: shop name falls back to settings, authed false', () async {
    await start(online: false, loggedIn: false);
    final s = c.read(hisabControllerProvider);
    expect(s.authed, isFalse);
    expect(s.role, isNull);
    expect(s.shopName, 'আমার দোকান');
    expect(HisabState.initial.ready, isFalse);
  });

  test('theme starts light; setTheme switches the state at once and saves it on the phone (ADR-0025)', () async {
    await start(online: false);
    expect(c.read(hisabControllerProvider).theme, 'light');
    expect(HisabState.initial.theme, 'light');
    final saving = c.read(hisabControllerProvider.notifier).setTheme('dark');
    expect(c.read(hisabControllerProvider).theme, 'dark', reason: 'the screen recolours before the write lands');
    await saving;
    expect((await c.read(localStoreProvider).settings()).theme, 'dark');
    await c.read(hisabControllerProvider.notifier).setTheme('system');
    expect((await c.read(localStoreProvider).settings()).theme, 'system');
    expect(c.read(hisabControllerProvider).theme, 'system');
  });
}
