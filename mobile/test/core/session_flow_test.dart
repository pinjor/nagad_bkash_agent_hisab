import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/providers.dart';
import 'package:hisab360/features/auth/session_actions.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';

const session = SessionRow(
  id: 'main',
  role: 'employee',
  userId: 'u2',
  shopId: 's1',
  name: 'কর্মী',
  phone: '01722222222',
  shopName: 'দোকান',
  deviceId: 'dev-1',
);

void main() {
  late Harness h;
  late ProviderContainer c;

  setUp(() async {
    h = Harness(online: false); // start quiet; tests go online when they need to
    await h.tokens.write('tok');
    await h.db.into(h.db.session).insert(session);
    c = ProviderContainer(overrides: h.overrides);
    c.listen(hisabControllerProvider, (_, _) {}, fireImmediately: true);
    await eventually(() => c.read(hisabControllerProvider).ready);
  });

  tearDown(() async {
    c.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await h.close();
  });

  test('logout clears session but keeps outbox', () async {
    await c.read(localStoreProvider).queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    h.http.routes['POST /api/logout'] = const FakeReply(200, {'ok': true});
    await performLogout(c.read(hisabApiProvider), c.read(localStoreProvider));
    expect(await c.read(localStoreProvider).session(), isNull);
    expect(await h.tokens.read(), isNull);
    expect(await c.read(localStoreProvider).countPending(), 1);
    expect(h.http.calls('POST /api/logout'), 1);
    await eventually(() => !c.read(hisabControllerProvider).authed);
  });

  test('logout works offline', () async {
    h.http.routes['POST /api/logout'] = null; // network down
    await performLogout(c.read(hisabApiProvider), c.read(localStoreProvider));
    expect(await c.read(localStoreProvider).session(), isNull);
    expect(await h.tokens.read(), isNull);
  });

  test('401 from balances returns to login and outbox survives; after re-login syncPending sends the same txn ids',
      () async {
    final store = c.read(localStoreProvider);
    final id = await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    // The sync goes through but the server answers nothing accepted; then the token is dead.
    h.http.routes['POST /api/sync'] = const FakeReply(200, {
      'accepted': {'transactions': [], 'legs': [], 'people': [], 'loans': [], 'loan_events': []},
      'rejected': [],
    });
    h.http.routes['GET /api/balances'] = const FakeReply(401, {'error': 'unauthorized'});
    h.http.routes['GET /api/today'] = const FakeReply(401, {'error': 'unauthorized'});
    h.setOnline(true);
    await eventually(() => c.read(hisabControllerProvider).online);
    await c.read(hisabControllerProvider.notifier).syncNow();
    await eventually(() => !c.read(hisabControllerProvider).authed);
    expect(await store.session(), isNull);
    expect(await h.tokens.read(), isNull);
    expect(await store.countPending(), 1);

    // Log in again (as the login screen does).
    h.http.routes['POST /api/login'] = const FakeReply(200, {
      'token': 'tok-2',
      'role': 'employee',
      'user_id': 'u2',
      'shop_id': 's1',
      'name': 'কর্মী',
      'shop_name': 'দোকান',
    });
    final result = await c.read(hisabApiProvider).login('01722222222', '1234');
    await saveLogin(store, result);
    final sent = h.http.calls('POST /api/sync');
    await c.read(syncEngineProvider).syncPending();
    expect(h.http.calls('POST /api/sync'), greaterThan(sent));
    final body = h.http.lastBody('POST /api/sync')! as Map;
    expect([for (final t in body['transactions'] as List) (t as Map)['id']], [id]);
    expect(h.http.requests.last.headers['Authorization'], 'Bearer tok-2');
  });
}
