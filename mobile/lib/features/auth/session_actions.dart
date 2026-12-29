import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/hisab_api.dart';
import '../../core/api/models.dart';
import '../../core/db/database.dart';
import '../../core/db/local_store.dart';
import '../../core/ids.dart';
import '../../core/providers.dart';
import '../../core/sync/lang_sync.dart';

/// After a successful login (web Login.tsx): settings first, then the session with a
/// fresh device id. The token is already in secure storage (HisabApi.login).
Future<void> saveLogin(LocalStore store, LoginResult r) async {
  await store.updateSettings(SettingsCompanion(
    shopName: Value(r.shopName),
    shopId: Value(r.shopId),
    ownerName: r.role == 'admin' ? Value(r.name) : const Value.absent(),
  ));
  await store.saveSession(SessionRow(
    id: 'main',
    role: r.role,
    userId: r.userId,
    shopId: r.shopId,
    name: r.name,
    phone: '',
    shopName: r.shopName,
    deviceId: newId(),
  ));
  // ভাষা of this account (ADR-0026); a choice left pending by someone else is not theirs.
  await store.dropPendingLang();
  if (r.hasLang) await store.adoptLang(r.lang);
}

/// Ends the session even offline (web: "অফলাইনেও বের হবে"). The outbox is kept.
/// A waiting ভাষা choice is sent first (it belongs to this account), then dropped (ADR-0026).
Future<void> performLogout(HisabApi api, LocalStore store) async {
  await pushLang(api, store);
  await api.logout();
  await store.dropPendingLang();
  await store.clearSession();
}

/// The name chip's লগ আউট.
Future<void> logout(WidgetRef ref) => performLogout(ref.read(hisabApiProvider), ref.read(localStoreProvider));
