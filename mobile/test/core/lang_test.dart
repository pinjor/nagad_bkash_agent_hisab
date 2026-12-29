import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/hisab_api.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/auth/token_store.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/sync/sync_engine.dart';
import 'package:hisab360/features/auth/session_actions.dart';

import '../support/fake_http.dart';

// ভাষা per person (ADR-0026), the same cases as the web's lang.test.ts.
void main() {
  late AppDatabase db;
  late LocalStore store;
  late FakeHttp http;
  late HisabApi api;
  late SyncEngine engine;
  const session = SessionRow(id: 'main', role: 'employee', userId: 'u1', shopId: 's1', name: 'রহিম', phone: '', shopName: 'দোকান', deviceId: 'dev-1');

  // Requests made while offline failed: they are not "sent".
  final failed = <Object>{};
  var offFrom = -1;
  void online(bool on) {
    if (!on) offFrom = http.requests.length;
    if (on && offFrom >= 0) failed.addAll(http.requests.sublist(offFrom));
    if (on) offFrom = -1;
    http.routes['POST /api/me/lang'] = on ? const FakeReply(200, {'lang': 'x'}) : null;
  }

  List<String> sent() => [
        for (final (i, r) in http.requests.indexed)
          if ('${r.method} ${r.path}' == 'POST /api/me/lang' && !failed.contains(r) && (offFrom < 0 || i < offFrom))
            jsonDecode(r.data is String ? r.data as String : jsonEncode(r.data))['lang'] as String,
      ];
  Future<SettingsRow> settings() => store.settings();

  setUp(() async {
    db = AppDatabase.memory();
    store = LocalStore(db);
    await store.settings();
    await store.saveSession(session);
    http = FakeHttp();
    failed.clear();
    offFrom = -1;
    final tokens = MemoryTokenStore();
    await tokens.write('tok');
    api = HisabApi(Dio(BaseOptions(baseUrl: 'https://test.local'))..httpClientAdapter = http, tokens);
    engine = SyncEngine(store: store, api: api);
    online(true);
  });
  tearDown(() => db.close());

  test('chooseLang applies at once and sends', () async {
    await store.chooseLang(Lang.en);
    final s = await settings();
    expect([s.lang, s.digits, s.langPending], ['en', 'en', true]);
    await engine.pushLang();
    expect(sent(), ['en']);
    expect((await settings()).langPending, isFalse);
  });

  test('offline keeps it pending; the next syncPending sends it', () async {
    online(false);
    await store.chooseLang(Lang.bnEn);
    await engine.pushLang();
    expect((await settings()).langPending, isTrue);
    online(true);
    await engine.syncPending();
    expect(sent(), ['bn-en']);
    expect((await settings()).langPending, isFalse);
  });

  test('the latest of two offline choices is sent', () async {
    online(false);
    await store.chooseLang(Lang.en);
    await engine.pushLang();
    await store.chooseLang(Lang.bnEn);
    online(true);
    await engine.syncPending();
    expect(sent(), ['bn-en']);
    expect((await settings()).digits, 'en');
  });

  test('a pending choice survives a refresh', () async {
    online(false);
    await store.chooseLang(Lang.en);
    await engine.pushLang();
    await store.adoptLang('bn');
    final s = await settings();
    expect([s.lang, s.digits, s.langPending], ['en', 'en', true]);
  });

  test('refresh adopts the account language when nothing is pending; an older server changes nothing', () async {
    http.routes['GET /api/me'] = const FakeReply(200, {'role': 'employee', 'lang': 'en'});
    await engine.refreshRole();
    expect([(await settings()).lang, (await settings()).digits], ['en', 'en']);
    http.routes['GET /api/me'] = const FakeReply(200, {'role': 'employee'});
    await engine.refreshRole();
    expect((await settings()).lang, 'en');
  });

  test('a second account with no language does not inherit the first one\'s English', () async {
    await store.chooseLang(Lang.en);
    await engine.pushLang();
    await store.adoptLang(null);
    final s = await settings();
    expect(s.lang, isNull);
    expect(langOf(s.lang, s.digits == 'en' ? Digits.en : Digits.bn), Lang.bnEn);
  });

  test('logout drops a pending language', () async {
    online(false);
    await store.chooseLang(Lang.en);
    await performLogout(api, store);
    online(true);
    await store.saveSession(session.copyWith(userId: 'u2'));
    await engine.syncPending();
    expect(sent(), isEmpty);
    expect((await settings()).langPending, isFalse);
  });

  test('the login screen keeps the phone\'s last language', () async {
    await store.chooseLang(Lang.en);
    await performLogout(api, store);
    expect(sent(), ['en'], reason: 'sent before the session ends');
    expect((await settings()).lang, 'en');
  });

  test('login adopts the account language and drops a stale pending one', () async {
    online(false);
    await store.chooseLang(Lang.en);
    await saveLogin(store, const LoginResult(token: 't', role: 'employee', userId: 'u2', shopId: 's1', name: 'করিম', shopName: 'দোকান', lang: 'bn-en', hasLang: true));
    final s = await settings();
    expect([s.lang, s.langPending], ['bn-en', false]);
  });
}
