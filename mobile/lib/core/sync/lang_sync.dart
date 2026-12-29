import 'package:drift/drift.dart' show Value;

import '../api/hisab_api.dart';
import '../db/database.dart';
import '../db/local_store.dart';

/// One queue per store (the app has one); a global future would outlive the zone it was made in.
final _chains = Expando<Future<void>>('lang_sync');

/// Sends a pending ভাষা choice to the account (ADR-0026, web lang.ts `pushLang`), one send at a time so two
/// quick choices arrive in order. It stays pending when offline or refused; the latest choice wins.
Future<void> pushLang(HisabApi api, LocalStore store) {
  final previous = _chains[store] ?? Future<void>.value();
  final next = previous.then((_) => _send(api, store), onError: (Object _) => _send(api, store));
  _chains[store] = next.catchError((Object _) {});
  return next;
}

Future<void> _send(HisabApi api, LocalStore store) async {
  final settings = await store.settings();
  final lang = settings.lang;
  if (!settings.langPending || lang == null || await store.session() == null) return;
  try {
    await api.setLang(lang);
  } on Object {
    return;
  }
  await store.db.transaction(() async {
    if ((await store.settings()).lang == lang) {
      await store.updateSettings(const SettingsCompanion(langPending: Value(false)));
    }
  });
}
