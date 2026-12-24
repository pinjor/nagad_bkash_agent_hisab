import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/hisab_api.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/auth/token_store.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/features/khata/khata_data.dart';

import '../support/fake_http.dart';

CachedLoan serverLoan(String id, String personId, String name) => CachedLoan(
      id: id,
      personId: personId,
      personName: name,
      direction: 'lend',
      principalPaisa: 50000,
      remainingPaisa: 50000,
      pocketId: 'CASH',
      openedAt: '2026-12-20T04:00:00.000Z',
      status: 'open',
      writer: 'মালিক',
    );

Map<String, dynamic> personJson(String id, String name) =>
    {'id': id, 'name': name, 'phone': '', 'created_at': '2026-12-01T00:00:00.000Z', 'writer': 'মালিক'};

void main() {
  late AppDatabase db;
  late LocalStore store;
  late FakeHttp http;
  late HisabApi api;

  setUp(() async {
    db = AppDatabase.memory();
    store = LocalStore(db);
    http = FakeHttp();
    final tokens = MemoryTokenStore();
    await tokens.write('tok');
    api = HisabApi(Dio(BaseOptions(baseUrl: 'https://test.local'))..httpClientAdapter = http, tokens);
    final cache = LedgerCache(
      pockets: const {'CASH': 100000},
      today: const TodayTotals(),
      lendOpen: 0,
      borrowOpen: 0,
      lendCount: 0,
      borrowCount: 0,
      configured: true,
      people: const [CachedPerson(id: 'p1', name: 'করিম', phone: '01711111111', writer: 'মালিক')],
      loans: [serverLoan('L1', 'p1', 'করিম')],
    );
    await store.updateSettings(SettingsCompanion(cacheJson: Value(jsonEncode(cache.toJson()))));
  });
  tearDown(() => db.close());

  test('offline uses cache plus pending people and loans', () async {
    final local = await store.queuePerson('নতুন', '');
    final loanId = await store.queueLoan(personId: local, direction: 'borrow', principalPaisa: 2000, pocketId: 'CASH');
    final data = await loadKhata(store: store, api: api, online: false);
    expect(http.requests, isEmpty);
    expect(data.people.map((p) => (p.id, p.name, p.pending)), [('p1', 'করিম', false), (local, 'নতুন', true)]);
    expect(data.people.first.phone, '01711111111');
    expect(data.loans.map((l) => (l.id, l.pending)), [('L1', false), (loanId, true)]);
    expect(data.loans.last.personName, 'নতুন');
  });

  test('online prefers server', () async {
    http.routes['GET /api/people'] = FakeReply(200, [personJson('p2', 'রহিম')]);
    http.routes['GET /api/loans'] = FakeReply(200, [serverLoan('L2', 'p2', 'রহিম').toJson()]);
    final data = await loadKhata(store: store, api: api, online: true);
    expect(data.people.map((p) => p.id), ['p2']);
    expect(data.loans.map((l) => l.id), ['L2']);
  });

  test('server error falls back to cache', () async {
    http.routes['GET /api/people'] = const FakeReply(500, {'error': 'boom'});
    http.routes['GET /api/loans'] = const FakeReply(200, []);
    final data = await loadKhata(store: store, api: api, online: true);
    expect(data.people.map((p) => p.id), ['p1']);
    expect(data.loans.map((l) => l.id), ['L1']);
  });

  test('pending person not duplicated once server has it', () async {
    final local = await store.queuePerson('নতুন', '');
    http.routes['GET /api/people'] = FakeReply(200, [personJson(local, 'নতুন (সার্ভার)')]);
    http.routes['GET /api/loans'] = const FakeReply(200, []);
    final data = await loadKhata(store: store, api: api, online: true);
    expect(data.people.map((p) => (p.id, p.name, p.pending)), [(local, 'নতুন (সার্ভার)', false)]);
  });

  test('loan to a pending person shows the local name', () async {
    final local = await store.queuePerson('সুমন', '');
    final loanId = await store.queueLoan(personId: local, direction: 'lend', principalPaisa: 3000, pocketId: 'CASH');
    http.routes['GET /api/people'] = const FakeReply(200, []);
    http.routes['GET /api/loans'] = const FakeReply(200, []);
    final data = await loadKhata(store: store, api: api, online: true);
    final loan = data.loans.single;
    expect(loan.id, loanId);
    expect(loan.pending, isTrue);
    expect(loan.personName, 'সুমন');
  });
}
