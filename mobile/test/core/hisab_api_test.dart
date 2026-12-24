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
}
