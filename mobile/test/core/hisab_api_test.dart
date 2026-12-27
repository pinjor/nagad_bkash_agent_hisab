import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/api_error.dart';
import 'package:hisab360/core/api/hisab_api.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/auth/token_store.dart';

import '../support/fake_http.dart';
import '../support/fixture.dart';

void main() {
  late FakeHttp http;
  late MemoryTokenStore tokens;
  late HisabApi api;
  late int unauthorized;

  setUp(() {
    http = FakeHttp();
    tokens = MemoryTokenStore();
    unauthorized = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://test.local'))..httpClientAdapter = http;
    api = HisabApi(dio, tokens, onUnauthorized: () => unauthorized++);
  });

  const loginBody = {
    'token': 'tok-1',
    'role': 'admin',
    'user_id': 'u1',
    'shop_id': 's1',
    'name': 'মালিক',
    'shop_name': 'দোকান',
  };

  test('login posts {phone,pin} and stores token', () async {
    http.routes['POST /api/login'] = const FakeReply(200, loginBody);
    final result = await api.login('01711111111', '1234');
    expect(http.lastBody('POST /api/login'), {'phone': '01711111111', 'pin': '1234'});
    expect(result.token, 'tok-1');
    expect(result.role, 'admin');
    expect(result.shopName, 'দোকান');
    expect(await tokens.read(), 'tok-1');
  });

  test('requests carry Bearer token', () async {
    await tokens.write('tok-9');
    http.routes['GET /api/today'] = const FakeReply(200, {
      'sale_paisa': 100,
      'cash_out_paisa': 0,
      'lend_paisa': 0,
      'borrow_paisa': 0,
      'txn_count': 1,
    });
    final today = await api.today();
    expect(today.salePaisa, 100);
    expect(http.requests.single.headers['Authorization'], 'Bearer tok-9');
  });

  test('no token means no Authorization header', () async {
    http.routes['GET /api/app/version'] = const FakeReply(200, {
      'android': {'min_build': 2, 'latest_build': 5, 'store_url': 'https://play.example'},
    });
    final v = await api.appVersion();
    expect(v.minBuild, 2);
    expect(v.latestBuild, 5);
    expect(v.storeUrl, 'https://play.example');
    expect(http.requests.single.headers.containsKey('Authorization'), isFalse);
  });

  test('401 on balances calls onUnauthorized', () async {
    await tokens.write('old');
    http.routes['GET /api/balances'] = const FakeReply(401, {'error': 'unauthorized'});
    await expectLater(api.balances(), throwsA(isA<ApiError>().having((e) => e.status, 'status', 401)));
    expect(unauthorized, 1);
  });

  test('401 on login does not call onUnauthorized and throws ApiError(401,bad_login)', () async {
    http.routes['POST /api/login'] = const FakeReply(401, {'error': 'bad_login'});
    await expectLater(
      api.login('01711111111', '0000'),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 401).having((e) => e.code, 'code', 'bad_login')),
    );
    expect(unauthorized, 0);
    expect(await tokens.read(), isNull);
  });

  test('409 maps to ApiError(409,phone_taken)', () async {
    http.routes['POST /api/me/phone'] = const FakeReply(409, {'error': 'phone_taken'});
    await expectLater(
      api.setOwnPhone('01722222222'),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 409).having((e) => e.code, 'code', 'phone_taken')),
    );
  });

  test('an error body without "error" maps to failed', () async {
    http.routes['GET /api/people'] = const FakeReply(500, {'oops': true});
    await expectLater(api.people(), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'failed')));
  });

  test('connection error maps to ApiError(0,network)', () async {
    http.routes['GET /api/balances'] = null;
    await expectLater(
      api.balances(),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 0).having((e) => e.code, 'code', 'network')),
    );
    expect(unauthorized, 0);
  });

  test('logout clears the token even when the request fails', () async {
    await tokens.write('tok');
    http.routes['POST /api/logout'] = null;
    await api.logout();
    expect(await tokens.read(), isNull);
  });

  test('reportDays sends the web query and parses lines', () async {
    http.routes['GET /api/reports/days'] = const FakeReply(200, {
      'days': [
        {
          'date': '2026-12-24',
          'lines': [
            {
              'id': 't1',
              'txn_type': 'CASH_IN',
              'amount_paisa': '50000',
              'created_at': '2026-12-24T04:00:00.000Z',
              'actor': 'মালিক',
              'pocket_id': 'BKASH',
              'phone': '01711111111',
              'party': '',
            },
          ],
        },
      ],
    });
    final days = await api.reportDays(range: '30', kind: 'CASH_IN', pocket: 'BKASH');
    final q = http.requests.single.queryParameters;
    expect(q, {'range': '30', 'kind': 'CASH_IN', 'pocket': 'BKASH'});
    expect(days.single.lines.single.amountPaisa, 50000); // bigint-as-string tolerated
    expect(days.single.lines.single.pocketId, 'BKASH');
  });

  group('owner edit and বাতিল (ADR-0017)', () {
    test('reportDays(voided: true) asks for বাতিল lines and reads status and edited', () async {
      http.routes['GET /api/reports/days'] = const FakeReply(200, {
        'days': [
          {
            'date': '2026-12-27',
            'lines': [
              {'id': 't1', 'txn_type': 'CASH_IN', 'amount_paisa': 100, 'created_at': '', 'actor': '', 'pocket_id': 'CASH', 'phone': '', 'party': '', 'status': 'void', 'edited': true},
              {'id': 't2', 'txn_type': 'CASH_IN', 'amount_paisa': 100, 'created_at': '', 'actor': '', 'pocket_id': 'CASH', 'phone': '', 'party': ''},
            ],
          },
        ],
      });
      final days = await api.reportDays(range: 'today', voided: true);
      expect(http.requests.single.queryParameters['voided'], '1');
      final [gone, old] = days.single.lines;
      expect(gone.isVoid, isTrue);
      expect(gone.edited, isTrue);
      expect(old.isVoid, isFalse, reason: 'an old server sends no status: active');
      expect(old.edited, isFalse);
    });

    test('editEntry posts the change and reads it back', () async {
      http.routes['POST /api/transactions/t1/edit'] = const FakeReply(200, {'id': 't1', 'amount_paisa': 70000, 'pocket_id': 'NAGAD', 'phone': '01711111111', 'party': ''});
      final done = await api.editEntry('t1', const EntryChange(amountPaisa: 70000, pocketId: 'NAGAD', phone: '01711111111', party: ''));
      expect(http.lastBody('POST /api/transactions/t1/edit'), {'amount_paisa': 70000, 'pocket_id': 'NAGAD', 'phone': '01711111111', 'party': ''});
      expect(done.amountPaisa, 70000);
      expect(done.pocketId, 'NAGAD');
    });

    test('a refused edit is an ApiError with the server code', () async {
      http.routes['POST /api/transactions/t1/edit'] = const FakeReply(409, {'error': 'over_balance'});
      await expectLater(
        api.editEntry('t1', const EntryChange(amountPaisa: 1, pocketId: 'CASH', phone: '01711111111', party: '')),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'over_balance')),
      );
    });

    test('edits reads the history', () async {
      http.routes['GET /api/edits'] = const FakeReply(200, [
        {'action': 'edit', 'before': {'amount_paisa': 40000}, 'after': {'amount_paisa': 50000}, 'actor': 'মালিক', 'at': '2026-12-27T10:00:00.000Z'},
      ]);
      final rows = await api.edits('transaction', 't1');
      expect(http.requests.single.queryParameters, {'entity': 'transaction', 'id': 't1'});
      expect(rows.single.action, 'edit');
      expect(rows.single.before['amount_paisa'], 40000);
      expect(rows.single.actor, 'মালিক');
    });
  });

  group('খাতা owner edit and বাতিল (ADR-0018)', () {
    test('editPerson, deletePerson, editLoan, voidLoan and voidRepayment post to their routes', () async {
      http.routes['POST /api/people/p1/edit'] = const FakeReply(200, {'id': 'p1', 'name': 'রহিম', 'phone': ''});
      http.routes['POST /api/people/p1/delete'] = const FakeReply(200, {'id': 'p1', 'loans': 2, 'repayments': 3});
      http.routes['POST /api/loans/l1/edit'] = const FakeReply(200, {'id': 'l1', 'status': 'open', 'remaining_paisa': 6000});
      http.routes['POST /api/loans/l1/void'] = const FakeReply(200, {'id': 'l1', 'repayments': 1});
      http.routes['POST /api/loan-events/e1/void'] = const FakeReply(200, {'id': 'e1', 'loan_id': 'l1'});
      await api.editPerson('p1', name: 'রহিম', phone: '');
      expect(http.lastBody('POST /api/people/p1/edit'), {'name': 'রহিম', 'phone': ''});
      await api.deletePerson('p1');
      await api.editLoan('l1', principalPaisa: 6000, pocketId: 'NAGAD', dueAt: null);
      expect(http.lastBody('POST /api/loans/l1/edit'), {'principal_paisa': 6000, 'pocket_id': 'NAGAD', 'due_at': null});
      await api.voidLoan('l1');
      await api.voidRepayment('e1');
      expect(http.requests.map((r) => '${r.method} ${r.path}'), [
        'POST /api/people/p1/edit', 'POST /api/people/p1/delete', 'POST /api/loans/l1/edit', 'POST /api/loans/l1/void', 'POST /api/loan-events/e1/void',
      ]);
    });

    test('a refusal is an ApiError with the code', () async {
      http.routes['POST /api/loans/l1/edit'] = const FakeReply(409, {'error': 'below_repaid'});
      await expectLater(
        api.editLoan('l1', principalPaisa: 1, pocketId: 'CASH', dueAt: null),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'below_repaid')),
      );
    });
  });

  group('তথ্য and শুরুর হিসাব owner edit (ADR-0019)', () {
    test('editInfo, opening and editOpening use their routes', () async {
      http.routes['POST /api/info/t1/edit'] = const FakeReply(200, {'txn_id': 't1'});
      http.routes['GET /api/opening'] = const FakeReply(200, {'id': 'o1', 'pockets': {'CASH': 100000, 'BKASH': '5000'}});
      http.routes['POST /api/opening/edit'] = const FakeReply(200, {'id': 'o1', 'pockets': {}, 'amount_paisa': 0});
      await api.editInfo('t1', name: 'রহিম', address: 'বাজার', remarks: '');
      expect(http.lastBody('POST /api/info/t1/edit'), {'name': 'রহিম', 'address': 'বাজার', 'remarks': ''});
      final opening = await api.opening();
      expect(opening.id, 'o1');
      expect(opening.pockets, {'CASH': 100000, 'BKASH': 5000});
      await api.editOpening({'BKASH': 80000});
      expect(http.lastBody('POST /api/opening/edit'), {'pockets': {'BKASH': 80000}});
    });

    test('no opening yet reads as id null', () async {
      http.routes['GET /api/opening'] = const FakeReply(200, {'id': null, 'pockets': {}});
      final opening = await api.opening();
      expect(opening.id, isNull);
      expect(opening.pockets, isEmpty);
    });
  });

  test('reportDays with from/to sends them', () async {
    http.routes['GET /api/reports/days'] = const FakeReply(200, {'days': []});
    await api.reportDays(from: '2026-12-01', to: '2026-12-24');
    expect(http.requests.single.queryParameters['from'], '2026-12-01');
    expect(http.requests.single.queryParameters['to'], '2026-12-24');
  });

  test('setEmployeePin returns the saved pin', () async {
    http.routes['POST /api/employees/e1/pin'] = const FakeReply(200, {'ok': true, 'pin': '2222'});
    expect(await api.setEmployeePin('e1', '2222'), '2222');
  });

  test('employees(all: true) asks for switched-off staff and reads active', () async {
    http.routes['GET /api/employees'] = const FakeReply(200, [
      {'id': 'e1', 'name': 'রহিম', 'created_at': '2026-12-01T00:00:00Z', 'active': false, 'activity': []},
      {'id': 'e2', 'name': 'করিম', 'created_at': '2026-12-01T00:00:00Z', 'activity': []},
    ]);
    final rows = await api.employees(all: true);
    expect(http.requests.single.queryParameters['all'], '1');
    expect(rows.map((r) => r.active), [false, true], reason: 'a row without active (old server) is active');
    await api.employees();
    expect(http.requests.last.queryParameters.containsKey('all'), isFalse);
  });

  test('setEmployeeName returns the saved name; setEmployeeActive posts the flag', () async {
    http.routes['POST /api/employees/e1/name'] = const FakeReply(200, {'name': 'রহিম মিয়া'});
    http.routes['POST /api/employees/e1/active'] = const FakeReply(200, {'active': false});
    expect(await api.setEmployeeName('e1', 'রহিম মিয়া'), 'রহিম মিয়া');
    await api.setEmployeeActive('e1', false);
    expect(http.lastBody('POST /api/employees/e1/active'), {'active': false});
  });

  test('setEmployeeName maps 409 name_taken to an ApiError', () async {
    http.routes['POST /api/employees/e1/name'] = const FakeReply(409, {'error': 'name_taken'});
    await expectLater(api.setEmployeeName('e1', 'করিম'), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'name_taken')));
  });

  test('sync posts the payload and parses accepted + rejected', () async {
    http.routes['POST /api/sync'] = const FakeReply(200, {
      'accepted': {
        'transactions': ['t1'],
        'legs': ['l1'],
        'people': [],
        'loans': [],
        'loan_events': [],
      },
      'rejected': [
        {'id': 't2', 'reason': 'admin_only'},
      ],
    });
    const payload = SyncPayload(deviceId: 'd1', transactions: [], legs: [], people: [], loans: [], loanEvents: []);
    final res = await api.sync(payload);
    expect(http.lastBody('POST /api/sync'), {
      'device_id': 'd1',
      'transactions': [],
      'legs': [],
      'people': [],
      'loans': [],
      'loan_events': [],
      'txn_info': [],
    });
    expect(res.accepted.transactions, ['t1']);
    expect(res.rejected.single.reason, 'admin_only');
  });

  test('LedgerCache round-trips the web JSON', () {
    for (final c in fixtureCases('mergeLedger')) {
      final base = c['base'];
      if (base == null) continue;
      final json = Map<String, dynamic>.from(base as Map);
      expect(LedgerCache.fromJson(json).toJson(), json, reason: c['name'] as String);
    }
  });

  test('CachedLoan parses the server loan shape', () {
    final loan = CachedLoan.fromJson({
      'id': 'L1',
      'person_id': 'P1',
      'person_name': 'করিম',
      'direction': 'borrow',
      'principal_paisa': 900,
      'remaining_paisa': 400,
      'pocket_id': 'CASH',
      'opened_at': '2026-12-20T10:00:00.000Z',
      'due_at': '2026-12-25T00:00:00.000Z',
      'closed_at': null,
      'status': 'partial',
      'writer': 'মালিক',
      'events': [
        {'id': 'E1', 'loan_id': 'L1', 'type': 'open', 'amount_paisa': 900, 'at': '2026-12-20T10:00:00.000Z', 'note': '', 'writer': 'মালিক'},
      ],
    });
    expect(loan.remainingPaisa, 400);
    expect(loan.dueAt, '2026-12-25T00:00:00.000Z');
    expect(loan.events.single.amountPaisa, 900);
  });

  group('তথ্য', () {
    test('putPhoto sends the raw bytes with content-type and the phone/kind query', () async {
      await tokens.write('tok');
      http.routes['PUT /api/photos/p1'] = const FakeReply(200, {'ok': true});
      final bytes = Uint8List.fromList([0xff, 0xd8, 0xff]);
      await api.putPhoto('p1', phone: '01711111111', kind: 'nid', contentType: 'image/jpeg', bytes: bytes);
      final r = http.requests.single;
      expect(r.method, 'PUT');
      expect(r.queryParameters, {'phone': '01711111111', 'kind': 'nid'});
      expect(r.contentType, 'image/jpeg');
      expect(r.data, bytes);
      expect(r.headers['Authorization'], 'Bearer tok');
    });

    test('putPhoto 400 throws ApiError(400, bad_photo)', () async {
      http.routes['PUT /api/photos/p1'] = const FakeReply(400, {'error': 'bad_photo'});
      await expectLater(
        api.putPhoto('p1', phone: '01711111111', kind: 'nid', contentType: 'image/gif', bytes: Uint8List(1)),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 400).having((e) => e.code, 'code', 'bad_photo')),
      );
    });

    test('info() parses records', () async {
      http.routes['GET /api/info'] = const FakeReply(200, {
        'from': '2026-11-26',
        'to': '2026-12-25',
        'records': [
          {
            'txn_id': 't1',
            'date': '2026-12-25',
            'created_at': 1766640000000,
            'txn_type': 'CASH_IN',
            'amount_paisa': 10000,
            'pocket_id': 'BKASH',
            'status': 'active',
            'phone': '01711111111',
            'name': 'করিম',
            'address': 'ঢাকা',
            'remarks': '',
            'writer': 'মালিক',
            'photo_count': 2,
          },
        ],
      });
      final list = await api.info(from: '2026-11-26', to: '2026-12-25', q: 'করিম');
      expect(http.requests.single.queryParameters, {'from': '2026-11-26', 'to': '2026-12-25', 'q': 'করিম'});
      final r = list.single;
      expect((r.txnId, r.date, r.createdAt, r.txnType), ('t1', '2026-12-25', 1766640000000, 'CASH_IN'));
      expect((r.amountPaisa, r.pocketId, r.status), (10000, 'BKASH', 'active'));
      expect((r.phone, r.name, r.address, r.remarks, r.writer, r.photoCount), ('01711111111', 'করিম', 'ঢাকা', '', 'মালিক', 2));
    });

    test('info() leaves out empty filters', () async {
      http.routes['GET /api/info'] = const FakeReply(200, {'from': 'a', 'to': 'b', 'records': []});
      expect(await api.info(), isEmpty);
      expect(http.requests.single.queryParameters, isEmpty);
    });

    test('customer() parses found and not found', () async {
      http.routes['GET /api/customers/01711111111'] = const FakeReply(200, {
        'found': true,
        'phone': '01711111111',
        'name': 'করিম',
        'address': 'ঢাকা',
        'photo_count': 1,
        'photos': [
          {'id': 'p1', 'kind': 'nid', 'created_at': 5},
        ],
      });
      final c = await api.customer('01711111111');
      expect((c.found, c.name, c.address, c.photoCount), (true, 'করিম', 'ঢাকা', 1));
      expect((c.photos.single.id, c.photos.single.kind, c.photos.single.createdAt), ('p1', 'nid', 5));
      http.routes['GET /api/customers/01722222222'] = const FakeReply(200, {'found': false});
      final none = await api.customer('01722222222');
      expect((none.found, none.photoCount), (false, 0));
      expect(none.photos, isEmpty);
    });

    test('deletePhoto sends DELETE', () async {
      http.routes['DELETE /api/photos/p1'] = const FakeReply(200, {'ok': true});
      await api.deletePhoto('p1');
      expect(http.calls('DELETE /api/photos/p1'), 1);
    });
  });
}
