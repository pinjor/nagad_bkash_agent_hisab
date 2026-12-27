import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'owner_edit.dart';
import 'providers.dart';

/// Runs one owner change: online, synced, empty outbox (ADR-0017), then [send].
/// Returns the Bangla error to show, or '' when it went through.
Future<String> ownerRun(WidgetRef ref, Future<void> Function() send, {String repaid = ''}) async {
  try {
    final ready = await ownerReady(
      online: ref.read(hisabControllerProvider).online,
      syncNow: ref.read(hisabControllerProvider.notifier).syncNow,
      countPending: ref.read(localStoreProvider).countPending,
    );
    if (ready.isNotEmpty) return ready;
    await send();
    return '';
  } catch (cause) {
    return ownerError(cause, repaid: repaid);
  }
}
