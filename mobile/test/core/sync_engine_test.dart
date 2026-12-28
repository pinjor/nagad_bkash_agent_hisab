import 'dart:convert';
import 'dart:typed_data';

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
import '../support/fixture.dart';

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
    expect(txn.keys.toSet(), {'id', 'txn_type', 'amount_paisa', 'date', 'status', 'created_at', 'phone', 'party', 'loan_id'});
    expect(txn['party'], 'করিম');
    expect(txn['loan_id'], (p['loans'] as List).single['id'], reason: 'ADR-0017: the loan money names its loan');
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

  test('a repayment\'s money names its event; a plain entry names neither (ADR-0017)', () async {
    final personId = await store.queuePerson('করিম', '01711111111');
    final loanId = await store.queueLoan(personId: personId, direction: 'borrow', principalPaisa: 500, pocketId: 'BKASH');
    await store.queueRepayment(loanId: loanId, amountPaisa: 200, pocketId: 'BKASH', direction: 'borrow');
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100, phone: '01722222222');
    final p = (await engine.buildOutbox()).toJson();
    final txns = (p['transactions'] as List).cast<Map>();
    final repay = txns.singleWhere((t) => t['txn_type'] == 'REPAY_OUT');
    final event = (p['loan_events'] as List).cast<Map>().singleWhere((e) => e['type'] == 'repayment');
    expect(repay['loan_event_id'], event['id']);
    expect(repay.containsKey('loan_id'), isFalse);
    final plain = txns.singleWhere((t) => t['txn_type'] == 'CASH_IN');
    expect(plain.containsKey('loan_id'), isFalse);
    expect(plain.containsKey('loan_event_id'), isFalse);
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

  group('তথ্য', () {
    const info = TxnInfoInput(phone: '01711111111', name: 'করিম', address: 'ঢাকা', remarks: '');

    test('payload carries txn_info', () async {
      final id = await store.queueEntry(txnType: 'CASH_IN', pocketId: 'BKASH', amountPaisa: 10000, phone: '01711111111', info: info);
      final p = (await engine.buildOutbox()).toJson();
      final row = (p['txn_info'] as List).single as Map;
      expect(row.keys.toSet(), {'txn_id', 'phone', 'name', 'address', 'remarks', 'created_at'});
      expect(row['txn_id'], id);
      expect(row['name'], 'করিম');
      expect(row['address'], 'ঢাকা');
    });

    test('closed section adds no txn_info row', () async {
      await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
      final p = (await engine.buildOutbox()).toJson();
      expect(p['txn_info'], isEmpty);
    });

    test('accepted.txn_info purges them', () async {
      final id = await store.queueEntry(txnType: 'CASH_IN', pocketId: 'BKASH', amountPaisa: 10000, phone: '01711111111', info: info);
      final leg = (await store.snapshot()).legs.single.id;
      final body = accepted(transactions: [id], legs: [leg]);
      (body['accepted'] as Map)['txn_info'] = [id];
      http.routes['POST /api/sync'] = FakeReply(200, body);
      await engine.syncPending();
      expect(await db.select(db.txnInfo).get(), isEmpty);
    });

    test('info of a rejected txn is purged', () async {
      final id = await store.queueEntry(txnType: 'CASH_IN', pocketId: 'BKASH', amountPaisa: 10000, phone: '01711111111', info: info);
      http.routes['POST /api/sync'] = FakeReply(200, accepted(rejected: [
        {'id': id, 'reason': 'admin_only'},
        {'id': id, 'reason': 'bad_info'},
      ]));
      final out = await engine.syncPending();
      expect(out.pending, 0);
      expect(await db.select(db.txnInfo).get(), isEmpty);
    });

    test('info of an over_balance txn stays for the next sync', () async {
      final id = await store.queueEntry(txnType: 'CASH_OUT', pocketId: 'BKASH', amountPaisa: 999999, phone: '01711111111', info: info);
      http.routes['POST /api/sync'] = FakeReply(200, accepted(rejected: [
        {'id': id, 'reason': 'over_balance'},
        {'id': id, 'reason': 'bad_info'},
      ]));
      await engine.syncPending();
      expect((await db.select(db.txnInfo).get()).single.txnId, id);
    });

    test('uploadPhotos: 200 deletes, 400 drops, a SocketException or 500 keeps', () async {
      var n = 0;
      final s = LocalStore(db, newId: () => 'p${n++}');
      final e = SyncEngine(store: s, api: engine.api);
      final jpg = Uint8List.fromList([1, 2, 3]);
      await s.queuePhotos('01711111111', [
        for (var i = 0; i < 5; i++) (kind: 'nid', bytes: jpg, contentType: 'image/jpeg'),
      ]);
      http.routes['PUT /api/photos/p0'] = const FakeReply(200, {'ok': true});
      http.routes['PUT /api/photos/p1'] = const FakeReply(400, {'error': 'bad_photo'});
      http.routes['PUT /api/photos/p2'] = const FakeReply(500, {'error': 'failed'});
      http.routes['PUT /api/photos/p3'] = null; // offline
      http.routes['PUT /api/photos/p4'] = const FakeReply(200, {'ok': true});
      final r = await e.uploadPhotos();
      expect((r.sent, r.dropped, r.kept), (1, 1, 3));
      expect((await db.select(db.photos).get()).map((p) => p.id).toSet(), {'p2', 'p3', 'p4'});
      expect(http.calls('PUT /api/photos/p4'), 0, reason: 'after the first network error the rest wait');
      expect(await s.countPendingPhotos(), 3);
    });

    test('photoRetryDelay matches the parity fixture', () {
      for (final c in fixtureCases('photoRetryDelay')) {
        expect(photoRetryDelay(c['fails'] as int).inMilliseconds, c['out'], reason: 'fails ${c['fails']}');
      }
    });

    test('a photo the server refused (not 400) waits 1, 2, 4 min before the next try; others still go', () async {
      var n = 0;
      var clock = DateTime.utc(2026, 12, 25, 5);
      final t0 = clock;
      final s = LocalStore(db, newId: () => 'p${n++}');
      final e = SyncEngine(store: s, api: engine.api, now: () => clock);
      await s.queuePhotos('01711111111', [
        (kind: 'nid', bytes: Uint8List.fromList([1]), contentType: 'image/jpeg'),
        (kind: 'photo', bytes: Uint8List.fromList([2]), contentType: 'image/jpeg'),
      ]);
      http.routes['PUT /api/photos/p0'] = const FakeReply(413, {'error': 'too_large'});
      http.routes['PUT /api/photos/p1'] = const FakeReply(200, {'ok': true});
      Future<({int sent, int dropped, int kept})> at(Duration d) {
        clock = t0.add(d);
        return e.uploadPhotos();
      }

      int tries() => http.calls('PUT /api/photos/p0');
      var r = await at(Duration.zero);
      expect((r.sent, r.dropped, r.kept), (1, 0, 1));
      expect(tries(), 1);
      r = await at(const Duration(seconds: 59));
      expect((r.sent, r.dropped, r.kept), (0, 0, 1));
      expect(tries(), 1);
      await at(const Duration(seconds: 60));
      expect(tries(), 2);
      await at(const Duration(seconds: 60 + 119));
      expect(tries(), 2);
      await at(const Duration(seconds: 60 + 120));
      expect(tries(), 3);
      http.routes['PUT /api/photos/p0'] = const FakeReply(200, {'ok': true});
      await at(const Duration(seconds: 180 + 239));
      expect(tries(), 3);
      r = await at(const Duration(seconds: 180 + 240));
      expect((r.sent, r.dropped, r.kept), (1, 0, 0));
      expect(await s.countPendingPhotos(), 0);
    });

    test('photos upload after a sync even when the outbox is empty', () async {
      var n = 0;
      final s = LocalStore(db, newId: () => 'p${n++}');
      final e = SyncEngine(store: s, api: engine.api);
      await s.queuePhotos('01711111111', [(kind: 'photo', bytes: Uint8List.fromList([9]), contentType: 'image/png')]);
      http.routes['PUT /api/photos/p0'] = const FakeReply(200, {'ok': true});
      await e.syncPending();
      expect(http.calls('POST /api/sync'), 0);
      expect(http.calls('PUT /api/photos/p0'), 1);
      expect(await s.countPendingPhotos(), 0);
    });
  });

  group('role refresh (ADR-0022)', () {
    void serve() {
      http.routes['GET /api/balances'] = const FakeReply(200, balancesBody);
      http.routes['GET /api/today'] = const FakeReply(200, todayBody);
      http.routes['GET /api/people'] = const FakeReply(200, []);
      http.routes['GET /api/loans'] = const FakeReply(200, []);
    }

    test('refresh saves the role /api/me returns when it changed', () async {
      serve();
      http.routes['GET /api/me'] = const FakeReply(200, {'id': 'u1', 'role': 'admin', 'owner': false});
      await engine.refresh();
      expect((await store.session())!.role, 'admin');
    });

    test('refresh keeps the saved role when /api/me fails', () async {
      serve();
      http.routes['GET /api/me'] = const FakeReply(500, {'error': 'server'});
      await engine.refresh();
      expect((await store.session())!.role, 'employee');
    });
  });

  group('test reset (ADR-0024)', () {
    Future<void> cacheEpoch(int epoch) => store.updateSettings(SettingsCompanion(
          cacheJson: Value(jsonEncode({...balancesBody, 'today': todayBody, 'people': [], 'loans': [], 'data_epoch': epoch})),
          configured: const Value(true),
        ));
    Future<void> seed() async {
      await store.queueEntry(
        txnType: 'CASH_IN',
        pocketId: 'CASH',
        amountPaisa: 100,
        phone: '01722222222',
        info: const TxnInfoInput(phone: '01722222222', name: 'রহিম', address: '', remarks: ''),
      );
      await store.queuePerson('করিম', '');
      await store.queuePhotos('01722222222', [(kind: 'nid', bytes: Uint8List.fromList([1]), contentType: 'image/png')]);
    }

    Future<void> expectWiped() async {
      final snap = await store.snapshot();
      expect([snap.transactions, snap.legs, snap.people, snap.loans, snap.events, snap.info].every((t) => t.isEmpty), isTrue);
      expect(await store.countPendingPhotos(), 0);
      final settings = await store.settings();
      expect(settings.cacheJson, isNull);
      expect(settings.configured, isFalse);
      expect(await store.session(), isNotNull, reason: 'nobody is logged out');
    }

    test('sync sends the cached data_epoch', () async {
      await cacheEpoch(2);
      await seed();
      http.routes['POST /api/sync'] = FakeReply(200, accepted());
      http.routes['PUT /api/photos/p0'] = const FakeReply(200, {'ok': true});
      await engine.syncPending();
      expect((http.lastBody('POST /api/sync') as Map)['data_epoch'], 2);
    });

    test('a 409 data_reset wipes the outbox, photos and cache', () async {
      await cacheEpoch(2);
      await seed();
      http.routes['POST /api/sync'] = const FakeReply(409, {'error': 'data_reset'});
      final out = await engine.syncPending();
      expect(out.pending, 0);
      await expectWiped();
      expect(http.requests.where((r) => r.path.startsWith('/api/photos/')), isEmpty);
    });

    test('with only photos waiting, the epoch is checked before they upload', () async {
      await cacheEpoch(2);
      await store.queuePhotos('01722222222', [(kind: 'nid', bytes: Uint8List.fromList([1]), contentType: 'image/png')]);
      http.routes['POST /api/sync'] = const FakeReply(409, {'error': 'data_reset'});
      await engine.syncPending();
      expect(http.requests.map((r) => '${r.method} ${r.path}'), ['POST /api/sync']);
      expect(await store.countPendingPhotos(), 0);
    });

    test('rows refused as data_reset are dropped', () async {
      await seed();
      final snap = await store.snapshot();
      http.routes['POST /api/sync'] = FakeReply(200, accepted(rejected: [
        for (final t in snap.transactions) {'id': t.id, 'reason': 'data_reset'},
        for (final p in snap.people) {'id': p.id, 'reason': 'data_reset'},
      ]));
      final out = await engine.syncPending();
      expect(out.pending, 0);
      final after = await store.snapshot();
      expect(after.legs, isEmpty);
      expect(after.info, isEmpty);
    });

    test('refresh wipes the phone when the server epoch is higher, and caches the new one', () async {
      await cacheEpoch(1);
      await seed();
      http.routes['GET /api/balances'] = const FakeReply(200, {
        'pockets': {'CASH': 1000},
        'lend_open': 0,
        'borrow_open': 0,
        'lend_count': 0,
        'borrow_count': 0,
        'configured': false,
        'data_epoch': 2,
      });
      http.routes['GET /api/today'] = const FakeReply(200, todayBody);
      http.routes['GET /api/people'] = const FakeReply(200, []);
      http.routes['GET /api/loans'] = const FakeReply(200, []);
      final cache = await engine.refresh();
      expect(cache.dataEpoch, 2);
      expect((await store.snapshot()).transactions, isEmpty);
      expect(await store.countPendingPhotos(), 0);
      expect((await store.settings()).configured, isFalse);
    });

    test('refresh keeps everything when the epoch is the same or unknown', () async {
      await seed();
      http.routes['GET /api/balances'] = const FakeReply(200, {...balancesBody, 'data_epoch': 3});
      http.routes['GET /api/today'] = const FakeReply(200, todayBody);
      http.routes['GET /api/people'] = const FakeReply(200, []);
      http.routes['GET /api/loans'] = const FakeReply(200, []);
      await engine.refresh();
      await engine.refresh();
      expect((await store.snapshot()).transactions, hasLength(1));
    });

    test('epochChanged is true only when both are known and the server is ahead', () {
      expect(epochChanged(1, 2), isTrue);
      expect(epochChanged(2, 2), isFalse);
      expect(epochChanged(3, 2), isFalse);
      expect(epochChanged(null, 2), isFalse);
      expect(epochChanged(1, null), isFalse);
    });
  });
}
