import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../api/api_error.dart';
import '../api/hisab_api.dart';
import '../api/models.dart';
import '../db/database.dart';
import '../db/local_store.dart';
import 'lang_sync.dart' as lang_sync;

/// Result of one sync: rows still on the phone, and the server's refusals.
class SyncOutcome {
  const SyncOutcome({required this.pending, this.rejected = const []});
  final int pending;
  final List<Rejection> rejected;
}

/// How long a photo the server refused (not 400) waits before its next try:
/// 1, 2, 4 … min, at most 60 (web sync.ts `photoRetryDelay`, sync-protocol §6a).
Duration photoRetryDelay(int fails) {
  final ms = 60000 * (1 << (fails < 1 ? 0 : (fails - 1).clamp(0, 30)));
  return Duration(milliseconds: ms < 3600000 ? ms : 3600000);
}

/// True when the server's reset count is ahead of the cached one: the shop was reset (ADR-0024; web sync.ts).
bool epochChanged(int? cached, int? server) => cached != null && server != null && server > cached;

/// Uploads the outbox and refreshes the server copy, exactly as the web's
/// sync.ts `syncPending` and Provider.tsx `refresh` (docs/architecture/sync-protocol.md).
class SyncEngine {
  SyncEngine({required this.store, required this.api, DateTime Function()? now}) : _now = now ?? DateTime.now;
  final LocalStore store;
  final HisabApi api;
  final DateTime Function() _now;

  /// Refused photos and when each may be tried again; kept while the app runs.
  final Map<String, ({int fails, DateTime next})> _photoWait = {};

  Future<SyncOutcome>? _inFlight;

  /// Field mapping identical to the web's `buildOutbox`.
  Future<SyncPayload> buildOutbox() async {
    final session = await store.session();
    final snap = await store.snapshot();
    return SyncPayload(
      deviceId: session?.deviceId ?? 'local',
      dataEpoch: (await _cache())?.dataEpoch,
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
            if (t.loanId != null) 'loan_id': t.loanId,
            if (t.loanEventId != null) 'loan_event_id': t.loanEventId,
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
      txnInfo: [
        for (final i in snap.info)
          {
            'txn_id': i.txnId,
            'phone': i.phone,
            'name': i.name,
            'address': i.address,
            'remarks': i.remarks,
            'created_at': i.createdAt,
          },
      ],
    );
  }

  /// Single-flight: callers that arrive while a sync runs get the same result.
  /// Throws [ApiError] on network/server failure; the outbox is then untouched.
  Future<SyncOutcome> syncPending() => _inFlight ??= _sync().whenComplete(() => _inFlight = null);

  Future<SyncOutcome> _sync() async {
    if (await store.session() == null) return SyncOutcome(pending: await store.countPending());
    await pushLang();
    final payload = await buildOutbox();
    // With only photos waiting, an empty sync still runs when the epoch is known, so photos from before
    // a test reset never upload (ADR-0024, web sync.ts).
    if (payload.isEmpty && (payload.dataEpoch == null || await store.countPendingPhotos() == 0)) {
      await uploadPhotos();
      return const SyncOutcome(pending: 0);
    }
    final SyncResponse result;
    try {
      result = await api.sync(payload);
    } on ApiError catch (e) {
      if (e.status != 409 || e.code != 'data_reset') rethrow;
      await store.wipeLocal();
      return const SyncOutcome(pending: 0);
    }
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
    await store.dropReset([
      for (final r in result.rejected)
        if (r.reason == 'data_reset') r.id,
    ]);
    await uploadPhotos();
    return SyncOutcome(pending: await store.countPending(), rejected: result.rejected);
  }

  /// Sends queued তথ্য photos one at a time, oldest first (sync-protocol §6a):
  /// 200 deletes, 400 drops (it can never be stored), anything else keeps.
  /// After the first network error the rest wait for the next sync.
  Future<({int sent, int dropped, int kept})> uploadPhotos() async {
    var sent = 0, dropped = 0, kept = 0;
    var offline = false;
    for (final p in await store.pendingPhotos()) {
      final wait = _photoWait[p.id];
      if (offline || (wait != null && _now().isBefore(wait.next))) {
        kept++;
        continue;
      }
      try {
        await api.putPhoto(p.id, phone: p.phone, kind: p.kind, contentType: p.contentType, bytes: p.bytes);
        await store.deletePhoto(p.id);
        _photoWait.remove(p.id);
        sent++;
      } on ApiError catch (e) {
        if (e.status == 400) {
          await store.deletePhoto(p.id);
          _photoWait.remove(p.id);
          dropped++;
        } else {
          if (e.status == 0) {
            offline = true;
          } else {
            final fails = (wait?.fails ?? 0) + 1;
            _photoWait[p.id] = (fails: fails, next: _now().add(photoRetryDelay(fails)));
          }
          kept++;
        }
      }
    }
    return (sent: sent, dropped: dropped, kept: kept);
  }

  /// Pulls the server copy and saves it as `cache_json`. People and loans fall back
  /// to the previous copy when they can't be fetched. Never clears `configured`.
  Future<LedgerCache> refresh() async {
    final (balances, today) = await (api.balances(), api.today()).wait.catchError(
          (Object e) => throw (e is ParallelWaitError ? _firstError(e) : e),
        );
    var previous = await _cache();
    // The shop was reset since this phone last looked (ADR-0024): drop everything it holds from before.
    if (epochChanged(previous?.dataEpoch, balances.dataEpoch)) {
      await store.wipeLocal();
      previous = null;
    }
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
      dataEpoch: balances.dataEpoch,
    );
    await store.updateSettings(SettingsCompanion(
      cacheJson: Value(jsonEncode(cache.toJson())),
      configured: balances.configured ? const Value(true) : const Value.absent(),
    ));
    await refreshRole();
    return cache;
  }

  /// Sends a pending ভাষা choice (ADR-0026); see lang_sync.dart.
  Future<void> pushLang() => lang_sync.pushLang(api, store);

  /// Saves the role `/api/me` returns when it changed (ADR-0022), so menus follow a new role
  /// without logging out. Errors change nothing (web sync.ts `refreshRole`).
  Future<void> refreshRole() async {
    try {
      final me = await api.me();
      if (me.hasLang) await store.adoptLang(me.lang);
      final session = await store.session();
      if (session != null && (me.role == 'admin' || me.role == 'employee') && me.role != session.role) {
        await store.saveSession(session.copyWith(role: me.role));
      }
    } on Object {
      // keep the saved role
    }
  }

  Future<LedgerCache?> _cache() async {
    final raw = (await store.settings()).cacheJson;
    return raw == null || raw.isEmpty ? null : LedgerCache.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Object _firstError(ParallelWaitError e) {
    final errors = e.errors;
    if (errors is (AsyncError?, AsyncError?)) return (errors.$1 ?? errors.$2)!.error;
    return e;
  }
}
