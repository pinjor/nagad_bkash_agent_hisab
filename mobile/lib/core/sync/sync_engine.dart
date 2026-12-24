import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../api/api_error.dart';
import '../api/hisab_api.dart';
import '../api/models.dart';
import '../db/database.dart';
import '../db/local_store.dart';

/// Result of one sync: rows still on the phone, and the server's refusals.
class SyncOutcome {
  const SyncOutcome({required this.pending, this.rejected = const []});
  final int pending;
  final List<Rejection> rejected;
}

/// Uploads the outbox and refreshes the server copy, exactly as the web's
/// sync.ts `syncPending` and Provider.tsx `refresh` (docs/architecture/sync-protocol.md).
class SyncEngine {
  SyncEngine({required this.store, required this.api});
  final LocalStore store;
  final HisabApi api;

  Future<SyncOutcome>? _inFlight;

  /// Field mapping identical to the web's `buildOutbox`.
  Future<SyncPayload> buildOutbox() async {
    final session = await store.session();
    final snap = await store.snapshot();
    return SyncPayload(
      deviceId: session?.deviceId ?? 'local',
      transactions: [
        for (final t in snap.transactions)
          {
            'id': t.id,
            'txn_type': t.txnType,
            'amount_paisa': t.amountPaisa,
            'date': t.date,
            'status': t.status,
            'created_at': t.createdAt,
            if (t.voidReason != null) 'void_reason': t.voidReason,
            'phone': t.phone,
            'party': t.party,
          },
      ],
      legs: [
        for (final l in snap.legs) {'id': l.id, 'txn_id': l.txnId, 'pocket_id': l.pocketId, 'amount_paisa': l.amountPaisa},
      ],
      people: [
        for (final p in snap.people) {'id': p.id, 'name': p.name, 'phone': p.phone, 'created_at': p.createdAt},
      ],
      loans: [
        for (final l in snap.loans)
          {
            'id': l.id,
            'person_id': l.personId,
            'direction': l.direction,
            'principal_paisa': l.principalPaisa,
            'pocket_id': l.pocketId,
            'opened_at': l.openedAt,
            'due_at': l.dueAt,
          },
      ],
      loanEvents: [
        for (final e in snap.events)
          {
            'id': e.id,
            'loan_id': e.loanId,
            'type': e.type,
            'amount_paisa': e.amountPaisa,
            'at': e.at,
            if (e.note != null) 'note': e.note,
          },
      ],
    );
  }

  /// Single-flight: callers that arrive while a sync runs get the same result.
  /// Throws [ApiError] on network/server failure; the outbox is then untouched.
  Future<SyncOutcome> syncPending() => _inFlight ??= _sync().whenComplete(() => _inFlight = null);

  Future<SyncOutcome> _sync() async {
    if (await store.session() == null) return SyncOutcome(pending: await store.countPending());
    final payload = await buildOutbox();
    if (payload.isEmpty) return const SyncOutcome(pending: 0);
    final result = await api.sync(payload);
    final blocked = {
      for (final r in result.rejected)
        if (r.reason == 'admin_only') r.id,
    };
    final blockedLegs = [
      for (final leg in payload.legs)
        if (blocked.contains(leg['txn_id'])) leg['id'] as String,
    ];
    await store.purge(
      transactions: [...result.accepted.transactions, ...blocked],
      legs: [...result.accepted.legs, ...blockedLegs],
      people: result.accepted.people,
      loans: result.accepted.loans,
      loanEvents: [...result.accepted.loanEvents, ...blocked],
    );
    return SyncOutcome(pending: await store.countPending(), rejected: result.rejected);
  }

  /// Pulls the server copy and saves it as `cache_json`. People and loans fall back
  /// to the previous copy when they can't be fetched. Never clears `configured`.
  Future<LedgerCache> refresh() async {
    final (balances, today) = await (api.balances(), api.today()).wait.catchError(
          (Object e) => throw (e is ParallelWaitError ? _firstError(e) : e),
        );
    final raw = (await store.settings()).cacheJson;
    final previous = raw == null || raw.isEmpty ? null : LedgerCache.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    var people = previous?.people ?? const <CachedPerson>[];
    var loans = previous?.loans ?? const <CachedLoan>[];
    try {
      final (p, l) = await (api.people(), api.loans()).wait;
      people = [for (final x in p) x.toCached()];
      loans = l;
    } on ParallelWaitError {
      // phone keeps the last khata copy
    }
    final cache = LedgerCache(
      pockets: balances.pockets,
      today: today,
      lendOpen: balances.lendOpen,
      borrowOpen: balances.borrowOpen,
      lendCount: balances.lendCount,
      borrowCount: balances.borrowCount,
      configured: balances.configured,
      people: people,
      loans: loans,
    );
    await store.updateSettings(SettingsCompanion(
      cacheJson: Value(jsonEncode(cache.toJson())),
      configured: balances.configured ? const Value(true) : const Value.absent(),
    ));
    return cache;
  }

  static Object _firstError(ParallelWaitError e) {
    final errors = e.errors;
    if (errors is (AsyncError?, AsyncError?)) return (errors.$1 ?? errors.$2)!.error;
    return e;
  }
}
