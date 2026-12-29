import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/hisab_api.dart';
import 'auth/token_store.dart';
import 'db/database.dart';
import 'db/local_store.dart';
import 'l10n/text.dart';
import 'sync/sync_engine.dart';

export 'hisab_controller.dart' show hisabControllerProvider;

/// The on-device database (overridden with `AppDatabase.memory()` in tests).
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// থিম read from the phone before the first frame (`main.dart`), so ডার্ক never starts light (ADR-0025).
final bootThemeProvider = Provider<String>((ref) => 'light');

/// ভাষা read before the first frame (main.dart), so an English account never shows a Bangla screen first (ADR-0026).
final bootLangProvider = Provider<Lang>((ref) => Lang.bn);

final localStoreProvider = Provider<LocalStore>((ref) => LocalStore(ref.watch(databaseProvider)));

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final dioProvider = Provider<Dio>((ref) => HisabApi.defaultDio());

/// A 401 on any authenticated call clears the token and the session; the outbox stays
/// and the app shows login (spec §7.3).
final hisabApiProvider = Provider<HisabApi>((ref) {
  final tokens = ref.watch(tokenStoreProvider);
  final store = ref.watch(localStoreProvider);
  return HisabApi(ref.watch(dioProvider), tokens, onUnauthorized: () async {
    await tokens.clear();
    await store.clearSession();
  });
});

final syncEngineProvider = Provider<SyncEngine>(
  (ref) => SyncEngine(store: ref.watch(localStoreProvider), api: ref.watch(hisabApiProvider)),
);

/// The web syncs every 15 s while online and logged in (Provider.tsx).
const syncInterval = Duration(seconds: 15);

final syncTicksProvider = Provider<Stream<void>>((ref) => Stream<void>.periodic(syncInterval));

bool _isOnline(List<ConnectivityResult> r) => r.isNotEmpty && !r.contains(ConnectivityResult.none);

/// Whether the phone has a network (the web's `navigator.onLine`).
final onlineProvider = StreamProvider<bool>((ref) async* {
  final c = Connectivity();
  yield _isOnline(await c.checkConnectivity());
  yield* c.onConnectivityChanged.map(_isOnline);
});
