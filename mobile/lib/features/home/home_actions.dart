import '../../core/api/hisab_api.dart';
import '../../core/db/local_store.dart';

/// Web sync.ts `undoOpening`: delete the opening if it is still on the phone,
/// otherwise void it on the server (throws when that fails).
Future<void> undoOpening(LocalStore store, HisabApi api, String id) async {
  if (await store.undoOpeningLocal(id)) return;
  await api.voidTransaction(id);
}

/// How long ফিরিয়ে নিন stays on screen (web security.ts `UNDO_MS`).
const undoWindow = Duration(seconds: 10);
