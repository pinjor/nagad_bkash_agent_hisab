import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/api_error.dart';
import 'package:hisab360/core/api/hisab_api.dart';
import 'package:hisab360/core/auth/token_store.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/sync/sync_engine.dart';

import '../support/fake_http.dart';

Map<String, dynamic> accepted({
  List<String> transactions = const [],
  List<String> legs = const [],
  List<String> people = const [],
  List<String> loans = const [],
  List<String> loanEvents = const [],
  List<Map<String, String>> rejected = const [],
}) =>
    {
      'accepted': {
        'transactions': transactions,
        'legs': legs,
        'people': people,
        'loans': loans,
        'loan_events': loanEvents,
      },
      'rejected': rejected,
    };

const balancesBody = {
  'pockets': {'CASH': 1000},
  'lend_open': 0,
  'borrow_open': 0,
  'lend_count': 0,
  'borrow_count': 0,
  'configured': true,
};
const todayBody = {'sale_paisa': 0, 'cash_out_paisa': 0, 'lend_paisa': 0, 'borrow_paisa': 0, 'txn_count': 0};

void main() {
  late AppDatabase db;
  late LocalStore store;
  late FakeHttp http;
  late SyncEngine engine;

  setUp(() async {
    db = AppDatabase.memory();
    store = LocalStore(db);
    await store.saveSession(const SessionRow(
      id: 'main',
      role: 'employee',
      userId: 'u1',
      shopId: 's1',
      name: 'কর্মী',
      phone: '',
      shopName: 'দোকান',
      deviceId: 'dev-1',
    ));
    http = FakeHttp();
    final tokens = MemoryTokenStore();
    await tokens.write('tok');
    final dio = Dio(BaseOptions(baseUrl: 'https://test.local'))..httpClientAdapter = http;
    engine = SyncEngine(store: store, api: HisabApi(dio, tokens));
  });
  tearDown(() => db.close());

  test('empty outbox sends nothing', () async {
    final out = await engine.syncPending();
    expect(out.pending, 0);
    expect(out.rejected, isEmpty);
    expect(http.requests, isEmpty);
  });

  test('no session sends nothing and reports what is pending', () async {
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    await store.clearSession();
    final out = await engine.syncPending();
    expect(out.pending, 1);
    expect(http.requests, isEmpty);
  });

  test('buildOutbox maps fields exactly as the web', () async {
    final personId = await store.queuePerson('করিম', '01711111111');
    await store.queueLoan(personId: personId, direction: 'lend', principalPaisa: 500, pocketId: 'CASH');
    final p = (await engine.buildOutbox()).toJson();
    expect(p['device_id'], 'dev-1');
    final txn = (p['transactions'] as List).single as Map;
    expect(txn.keys.toSet(), {'id', 'txn_type', 'amount_paisa', 'date', 'status', 'created_at', 'phone', 'party'});
    expect(txn['party'], 'করিম');
    final leg = (p['legs'] as List).single as Map;
    expect(leg.keys.toSet(), {'id', 'txn_id', 'pocket_id', 'amount_paisa'});
    final person = (p['people'] as List).single as Map;
    expect(person.keys.toSet(), {'id', 'name', 'phone', 'created_at'});
    final loan = (p['loans'] as List).single as Map;
    expect(loan.keys.toSet(), {'id', 'person_id', 'direction', 'principal_paisa', 'pocket_id', 'opened_at', 'due_at'});
    expect(loan['due_at'], isNull);
    final event = (p['loan_events'] as List).single as Map;
    expect(event.keys.toSet(), {'id', 'loan_id', 'type', 'amount_paisa', 'at'});
  });

  test('accepted rows are purged, over_balance rows stay', () async {
    final keep = await store.queueEntry(txnType: 'CASH_OUT', pocketId: 'CASH', amountPaisa: 999999);
    final go = await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    final goLeg = (await store.snapshot()).legs.firstWhere((l) => l.txnId == go).id;
    http.routes['POST /api/sync'] = FakeReply(200, accepted(
      transactions: [go],
      legs: [goLeg],
      rejected: [
        {'id': keep, 'reason': 'over_balance'},
      ],
    ));
    final out = await engine.syncPending();
    expect(out.pending, 1);
    expect(out.rejected.single.reason, 'over_balance');
    final snap = await store.snapshot();
    expect(snap.transactions.single.id, keep);
    expect(snap.legs.single.txnId, keep);
  });

  test('admin_only txn is purged with its legs', () async {
    final id = await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100, pocketTo: 'BKASH');
    http.routes['POST /api/sync'] = FakeReply(200, accepted(rejected: [
      {'id': id, 'reason': 'admin_only'},
    ]));
    final out = await engine.syncPending();
    expect(out.pending, 0);
    expect((await store.snapshot()).legs, isEmpty);
  });

  test('admin_only repayment event id is purged from loan_events', () async {
    await store.queueRepayment(loanId: 'L1', amountPaisa: 100, pocketId: 'CASH', direction: 'lend');
    final snap = await store.snapshot();
    final eventId = snap.events.single.id;
    final txnId = snap.transactions.single.id;
    http.routes['POST /api/sync'] = FakeReply(200, accepted(
      transactions: [txnId],
      legs: [snap.legs.single.id],
      rejected: [
        {'id': eventId, 'reason': 'admin_only'},
      ],
    ));
    final out = await engine.syncPending();
    expect(out.pending, 0);
    expect((await store.snapshot()).events, isEmpty);
  });

  test('single-flight: concurrent callers share one request', () async {
    final id = await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    final leg = (await store.snapshot()).legs.single.id;
    http.delay = const Duration(milliseconds: 50);
    http.routes['POST /api/sync'] = FakeReply(200, accepted(transactions: [id], legs: [leg]));
    final results = await Future.wait([engine.syncPending(), engine.syncPending()]);
    expect(http.calls('POST /api/sync'), 1);
    expect(identical(results[0], results[1]), isTrue);
    expect(results[0].pending, 0);
    // A later call starts a new flight.
    await engine.syncPending();
    expect(http.calls('POST /api/sync'), 1); // outbox now empty → no request
  });

  test('network error leaves outbox intact and rethrows ApiError(0,network)', () async {
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    http.routes['POST /api/sync'] = null;
    await expectLater(
      engine.syncPending(),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 0).having((e) => e.code, 'code', 'network')),
    );
    expect(await store.countPending(), 1);
  });

  test('a 500 leaves the outbox intact', () async {
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    http.routes['POST /api/sync'] = const FakeReply(500, {'error': 'server'});
    await expectLater(engine.syncPending(), throwsA(isA<ApiError>()));
    expect(await store.countPending(), 1);
  });

  test('refresh keeps previous people/loans when /api/people fails', () async {
    await store.updateSettings(SettingsCompanion(
      cacheJson: Value(jsonEncode({
        'pockets': <String, int>{},
        'today': todayBody,
        'lend_open': 0,
        'borrow_open': 0,
        'lend_count': 0,
        'borrow_count': 0,
        'configured': false,
        'people': [
          {'id': 'p1', 'name': 'পুরনো', 'phone': ''},
        ],
        'loans': [],
      })),
    ));
    http.routes['GET /api/balances'] = const FakeReply(200, balancesBody);
    http.routes['GET /api/today'] = const FakeReply(200, todayBody);
    http.routes['GET /api/people'] = const FakeReply(500, {'error': 'server'});
    http.routes['GET /api/loans'] = const FakeReply(200, []);
    final cache = await engine.refresh();
    expect(cache.pockets['CASH'], 1000);
    expect(cache.people.single.name, 'পুরনো');
    final saved = jsonDecode((await store.settings()).cacheJson!) as Map<String, dynamic>;
    expect((saved['people'] as List).single['name'], 'পুরনো');
  });

  test('refresh sets configured when server says configured', () async {
    http.routes['GET /api/balances'] = const FakeReply(200, balancesBody);
    http.routes['GET /api/today'] = const FakeReply(200, todayBody);
    http.routes['GET /api/people'] = const FakeReply(200, [
      {'id': 'p1', 'name': 'করিম', 'phone': '', 'created_at': '2026-12-24T00:00:00.000Z', 'writer': 'মালিক'},
    ]);
    http.routes['GET /api/loans'] = const FakeReply(200, []);
    expect((await store.settings()).configured, isFalse);
    final cache = await engine.refresh();
    expect(cache.people.single.writer, 'মালিক');
    expect((await store.settings()).configured, isTrue);
  });

  test('refresh never clears configured when the server says not configured', () async {
    await store.updateSettings(const SettingsCompanion(configured: Value(true)));
    http.routes['GET /api/balances'] = FakeReply(200, Map.of(balancesBody)..['configured'] = false);
    http.routes['GET /api/today'] = const FakeReply(200, todayBody);
    http.routes['GET /api/people'] = const FakeReply(200, []);
    http.routes['GET /api/loans'] = const FakeReply(200, []);
    await engine.refresh();
    expect((await store.settings()).configured, isTrue);
  });
}
