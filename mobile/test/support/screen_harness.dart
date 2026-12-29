import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hisab360/app.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/l10n/text.dart' show langOf;
import 'package:hisab360/core/providers.dart' show bootLangProvider, bootThemeProvider;
import 'package:hisab360/features/shell/app_shell.dart';

import 'app_harness.dart';
import 'fake_http.dart';

/// Lets real async work (Dio, drift) run, pumping 1 ms of fake time each round.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 1));
  }
}

/// A server copy with the given pockets (all 7 default to 0).
LedgerCache sampleCache({
  Map<String, int>? pockets,
  TodayTotals today = const TodayTotals(),
  int lendOpen = 0,
  int borrowOpen = 0,
  bool configured = true,
  List<CachedPerson> people = const [],
  List<CachedLoan> loans = const [],
}) =>
    LedgerCache(
      pockets: {
        for (final id in ['CASH', 'BKASH', 'NAGAD', 'ROCKET', 'FLEXI', 'PHARMA', 'MOBILE']) id: 0,
        ...?pockets,
      },
      today: today,
      lendOpen: lendOpen,
      borrowOpen: borrowOpen,
      lendCount: 0,
      borrowCount: 0,
      configured: configured,
      people: people,
      loans: loans,
    );

/// Serves the cache as the server's answers, the way a real refresh would see them.
void serveCache(Harness h, LedgerCache c) {
  h.http.routes['GET /api/balances'] = FakeReply(200, {
    'pockets': c.pockets,
    'lend_open': c.lendOpen,
    'borrow_open': c.borrowOpen,
    'lend_count': c.lendCount,
    'borrow_count': c.borrowCount,
    'configured': c.configured,
  });
  h.http.routes['GET /api/today'] = FakeReply(200, c.today.toJson());
  h.http.routes['GET /api/people'] = FakeReply(200, [
    for (final p in c.people) {...p.toJson(), 'created_at': '2026-12-01T00:00:00.000Z'},
  ]);
  h.http.routes['GET /api/loans'] = FakeReply(200, [for (final l in c.loans) l.toJson()]);
}

/// The whole app with a seeded session, settings and server copy, on a fake server.
Future<Harness> pumpApp(
  WidgetTester t, {
  String location = '/',
  String role = 'admin',
  bool online = true,
  LedgerCache? cache,
  bool configured = true,
  Digits digits = Digits.bn,
  String theme = 'light',
  String? lang,
  Size size = const Size(390, 844),
  List<Override> overrides = const [],
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);

  final h = Harness(online: online);
  final c = cache ?? sampleCache(configured: configured);
  await t.runAsync(() async {
    await h.tokens.write('tok');
    await h.db.into(h.db.session).insert(SessionRow(
          id: 'main',
          role: role,
          userId: role == 'admin' ? 'u1' : 'u2',
          shopId: 's1',
          name: role == 'admin' ? 'মালিক' : 'রহিম',
          phone: '',
          shopName: 'রহিম স্টোর',
          deviceId: 'dev-1',
        ));
    await LocalStore(h.db).updateSettings(SettingsCompanion(
          cacheJson: Value(jsonEncode(c.toJson())),
          configured: Value(configured),
          digits: Value(lang != null ? (lang == 'bn' ? 'bn' : 'en') : digits == Digits.en ? 'en' : 'bn'),
          theme: Value(theme),
          lang: Value(lang),
          shopName: const Value('রহিম স্টোর'),
        ));
  });
  h.http.routes['POST /api/sync'] = const FakeReply(200, {
    'accepted': {'transactions': [], 'legs': [], 'people': [], 'loans': [], 'loan_events': []},
    'rejected': [],
  });
  serveCache(h, c);
  h.http.routes['GET /api/reports/days'] = const FakeReply(200, {'days': []});
  h.http.routes['GET /api/me'] = FakeReply(200, {
    'id': 'u1',
    'shop_id': 's1',
    'name': 'মালিক',
    'phone': '01711111111',
    'role': role, // the refresh saves /api/me's role (ADR-0022), so it follows the test's
    'shop_name': 'রহিম স্টোর',
    'pin': '1234',
    // a recent backup, so the home reminder (ADR-0020) stays away unless a test asks for it
    'last_export_at': DateTime.now().toUtc().toIso8601String(),
  });
  h.http.routes['GET /api/employees'] = const FakeReply(200, []);

  await t.pumpWidget(ProviderScope(
    overrides: [...h.overrides, bootThemeProvider.overrideWithValue(theme), bootLangProvider.overrideWithValue(langOf(lang, lang != null && lang != 'bn' ? Digits.en : digits)), ...overrides],
    child: HisabApp(router: buildRouter(initialLocation: location), gate: false),
  ));
  await settle(t);
  addTearDown(() async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await h.close();
    });
  });
  return h;
}

/// The app's router, to read or change the current location.
GoRouter routerOf(WidgetTester t) => GoRouter.of(t.element(find.byType(AppShell)));

/// Scrolls [f] into view, then taps it (the test font makes screens tall). The second
/// pump lets post-frame work land, such as PageChrome publishing the back arrow.
Future<void> tapOn(WidgetTester t, Finder f, {bool warnIfMissed = true}) async {
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first, warnIfMissed: warnIfMissed);
  await t.pump();
  await t.pump();
}

/// Scrolls [f] into view, then types [text] into it.
Future<void> typeInto(WidgetTester t, Finder f, String text) async {
  await t.ensureVisible(f.first);
  await t.pump();
  await t.enterText(f.first, text);
  await t.pump();
}

/// The header back arrow (AppShell), as the web's `usePageBack`.
final headerBack = find.byTooltip('পেছনে');
