import '../l10n/stored.dart';
import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../ids.dart' as ids;
import '../money.dart';
import '../l10n/text.dart';
import '../pockets.dart';
import 'database.dart';

/// Everything still on the phone, used by the ledger merge (Task 5).
class LocalSnapshot {
  const LocalSnapshot({
    required this.pocketIds,
    required this.transactions,
    required this.legs,
    required this.loans,
    required this.events,
    required this.people,
    this.info = const [],
  });
  final List<String> pocketIds;
  final List<TxnRow> transactions;
  final List<LegRow> legs;
  final List<LoanRow> loans;
  final List<LoanEventRow> events;
  final List<PersonRow> people;
  final List<TxnInfoRow> info;
}

/// What the তথ্য section adds to an entry (BR-36). The writer trims each field.
class TxnInfoInput {
  const TxnInfoInput({required this.phone, required this.name, this.address = '', this.remarks = ''});
  final String phone, name, address, remarks;
}

/// The local outbox writers, ported from src/features/foundations/db.ts and sync.ts.
/// Each multi-row write runs in one transaction: all rows or none.
class LocalStore {
  LocalStore(this.db, {String Function()? newId, DateTime Function()? clock})
      : _newId = newId ?? ids.newId,
        _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final String Function() _newId;
  final DateTime Function() _clock;

  int get _now => _clock().millisecondsSinceEpoch;
  String get _today => dhakaToday(now: _clock());

  // ---- session & settings ----

  Future<SessionRow?> session() =>
      (db.select(db.session)..where((s) => s.id.equals('main'))).getSingleOrNull();

  Future<void> saveSession(SessionRow s) => db.into(db.session).insertOnConflictUpdate(s.copyWith(id: 'main'));

  /// Removes the session only. The outbox stays, so pending rows sync after the next login.
  Future<void> clearSession() => (db.delete(db.session)..where((s) => s.id.equals('main'))).go();

  Future<SettingsRow> settings() =>
      (db.select(db.settings)..where((s) => s.id.equals('main'))).getSingle();

  Future<void> updateSettings(SettingsCompanion c) =>
      (db.update(db.settings)..where((s) => s.id.equals('main'))).write(c.copyWith(updatedAt: Value(_now)));

  /// ভাষা (ADR-0026): applies [lang] (words and digits) now; it stays pending until sent.
  Future<void> chooseLang(Lang lang) => updateSettings(SettingsCompanion(
        lang: Value(lang.code),
        digits: Value(digitsOf(lang) == Digits.en ? 'en' : 'bn'),
        langPending: const Value(true),
      ));

  /// The account's language from login or `/api/me`. Null (never chosen) falls back to the phone's digits.
  /// A choice still waiting to be sent wins.
  Future<void> adoptLang(String? server) => db.transaction(() async {
        if ((await settings()).langPending) return;
        final lang = langFromCode(server);
        await updateSettings(lang == null
            ? const SettingsCompanion(lang: Value(null))
            : SettingsCompanion(lang: Value(lang.code), digits: Value(digitsOf(lang) == Digits.en ? 'en' : 'bn')));
      });

  /// A pending choice belongs to the account that made it: dropped at logout and before a new login.
  Future<void> dropPendingLang() => updateSettings(const SettingsCompanion(langPending: Value(false)));

  /// The session's device id, or a fresh id when logged out (as the web's `deviceId()`).
  Future<String> _deviceId() async => (await session())?.deviceId ?? _newId();

  Future<String> _writer() async => (await session())?.name.trim() ?? '';

  Future<Map<String, dynamic>> _cache() async {
    final raw = (await settings()).cacheJson;
    if (raw == null || raw.isEmpty) return const {};
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  /// people row → cached people → fallback; trimmed, max 80 chars (web `partyName`).
  Future<String> _partyName(String personId, [String fallback = '']) async {
    final local = await (db.select(db.people)..where((p) => p.id.equals(personId))).getSingleOrNull();
    final cachedPeople = ((await _cache())['people'] as List?) ?? const [];
    final cached = cachedPeople.cast<Map<String, dynamic>>().where((p) => p['id'] == personId).firstOrNull;
    final name = (local?.name ?? cached?['name'] as String? ?? fallback).trim();
    return name.length > 80 ? name.substring(0, 80) : name;
  }

  TransactionsCompanion _txn({
    required String id,
    required String txnType,
    required int amountPaisa,
    required String deviceId,
    required String writer,
    required int now,
    String phone = '',
    String party = '',
    String? loanId,
    String? loanEventId,
  }) =>
      TransactionsCompanion.insert(
        id: id,
        txnType: txnType,
        amountPaisa: amountPaisa,
        date: _today,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
        phone: Value(phone),
        party: Value(party),
        writer: Value(writer),
        loanId: Value(loanId),
        loanEventId: Value(loanEventId),
      );

  // ---- writers ----

  /// [info] is the তথ্য record (BR-36); it is written in the same transaction.
  Future<String> queueEntry({
    required String txnType,
    required String pocketId,
    required int amountPaisa,
    String? pocketTo,
    String phone = '',
    String party = '',
    TxnInfoInput? info,
  }) async {
    final id = _newId();
    final now = _now;
    final deviceId = await _deviceId();
    final writer = await _writer();
    final legs = pocketTo != null && pocketTo.isNotEmpty
        ? [
            LegRow(id: _newId(), txnId: id, pocketId: pocketId, amountPaisa: -amountPaisa),
            LegRow(id: _newId(), txnId: id, pocketId: pocketTo, amountPaisa: amountPaisa),
          ]
        : [
            LegRow(id: _newId(), txnId: id, pocketId: pocketId, amountPaisa: txnType == 'CASH_OUT' ? -amountPaisa : amountPaisa),
          ];
    await db.transaction(() async {
      await db.into(db.transactions).insert(_txn(
            id: id,
            txnType: txnType,
            amountPaisa: amountPaisa,
            deviceId: deviceId,
            writer: writer,
            now: now,
            phone: phone,
            party: party,
          ));
      for (final leg in legs) {
        await db.into(db.txnLegs).insert(leg);
      }
      if (info != null) {
        await db.into(db.txnInfo).insert(TxnInfoRow(
              txnId: id,
              phone: info.phone.trim(),
              name: info.name.trim(),
              address: info.address.trim(),
              remarks: info.remarks.trim(),
              createdAt: now,
              writer: writer,
            ));
      }
    });
    return id;
  }

  /// Queues তথ্য photos for upload after the next sync (web `queuePhotos`).
  Future<void> queuePhotos(String phone, List<({String kind, Uint8List bytes, String contentType})> photos) async {
    final now = _now;
    final rows = [
      for (var i = 0; i < photos.length; i++)
        PhotoRow(
          id: _newId(),
          phone: phone.trim(),
          kind: photos[i].kind,
          contentType: photos[i].contentType.isEmpty ? 'image/jpeg' : photos[i].contentType,
          bytes: photos[i].bytes,
          createdAt: now + i,
        ),
    ];
    if (rows.isEmpty) return;
    await db.batch((b) => b.insertAll(db.photos, rows));
  }

  /// Photos still to upload, oldest first.
  Future<List<PhotoRow>> pendingPhotos() =>
      (db.select(db.photos)..orderBy([(p) => OrderingTerm.asc(p.createdAt), (p) => OrderingTerm.asc(p.id)])).get();

  Future<void> deletePhoto(String id) => (db.delete(db.photos)..where((p) => p.id.equals(id))).go();

  Future<int> countPendingPhotos() => db.photos.count().getSingle();

  /// Phones that still have a photo to upload (reads no image bytes).
  Future<Set<String>> pendingPhotoPhones() async {
    final q = db.selectOnly(db.photos, distinct: true)..addColumns([db.photos.phone]);
    return {for (final row in await q.get()) row.read(db.photos.phone)!};
  }

  Future<String> queuePerson(String name, String phone) async {
    final id = _newId();
    await db.into(db.people).insert(PeopleCompanion.insert(
          id: id,
          name: name.trim(),
          phone: Value(phone.trim()),
          writer: Value(await _writer()),
          createdAt: _now,
        ));
    return id;
  }

  Future<String> queueLoan({
    required String personId,
    required String direction,
    required int principalPaisa,
    required String pocketId,
    int? dueAt,
  }) async {
    final id = _newId();
    final now = _now;
    final deviceId = await _deviceId();
    final writer = await _writer();
    final party = await _partyName(personId);
    final lend = direction == 'lend';
    await db.transaction(() async {
      await db.into(db.loans).insert(LoansCompanion.insert(
            id: id,
            personId: personId,
            direction: direction,
            principalPaisa: principalPaisa,
            pocketId: pocketId,
            openedAt: now,
            dueAt: Value(dueAt),
            writer: Value(writer),
          ));
      await db.into(db.loanEvents).insert(LoanEventsCompanion.insert(
            id: _newId(),
            loanId: id,
            type: 'open',
            amountPaisa: principalPaisa,
            at: now,
            writer: Value(writer),
          ));
      final txnId = _newId();
      await db.into(db.transactions).insert(_txn(
            id: txnId,
            txnType: lend ? 'LEND' : 'BORROW',
            amountPaisa: principalPaisa,
            deviceId: deviceId,
            writer: writer,
            now: now,
            party: party,
            loanId: id,
          ));
      await db.into(db.txnLegs).insert(
            LegRow(id: _newId(), txnId: txnId, pocketId: pocketId, amountPaisa: lend ? -principalPaisa : principalPaisa),
          );
    });
    return id;
  }

  Future<void> queueRepayment({
    required String loanId,
    required int amountPaisa,
    required String pocketId,
    required String direction,
  }) async {
    final now = _now;
    final deviceId = await _deviceId();
    final writer = await _writer();
    final loan = await (db.select(db.loans)..where((l) => l.id.equals(loanId))).getSingleOrNull();
    final cachedLoans = ((await _cache())['loans'] as List?) ?? const [];
    final cached = cachedLoans.cast<Map<String, dynamic>>().where((l) => l['id'] == loanId).firstOrNull;
    final party = await _partyName(
      loan?.personId ?? cached?['person_id'] as String? ?? '',
      cached?['person_name'] as String? ?? '',
    );
    final lend = direction == 'lend';
    final eventId = _newId();
    await db.transaction(() async {
      await db.into(db.loanEvents).insert(LoanEventsCompanion.insert(
            id: eventId,
            loanId: loanId,
            type: 'repayment',
            amountPaisa: amountPaisa,
            at: now,
            writer: Value(writer),
          ));
      final txnId = _newId();
      await db.into(db.transactions).insert(_txn(
            id: txnId,
            txnType: lend ? 'REPAY_IN' : 'REPAY_OUT',
            amountPaisa: amountPaisa,
            deviceId: deviceId,
            writer: writer,
            now: now,
            party: party,
            loanEventId: eventId,
          ));
      await db.into(db.txnLegs).insert(
            LegRow(id: _newId(), txnId: txnId, pocketId: pocketId, amountPaisa: lend ? amountPaisa : -amountPaisa),
          );
    });
  }

  Future<String> saveOpening(Map<String, int> amounts, String shopName) async {
    final id = _newId();
    final now = _now;
    final deviceId = await _deviceId();
    await db.transaction(() async {
      await db.into(db.transactions).insert(_txn(
            id: id,
            txnType: 'OPENING',
            amountPaisa: amounts.values.fold(0, (a, b) => a + b),
            deviceId: deviceId,
            writer: '',
            now: now,
          ));
      for (final e in amounts.entries) {
        await db.into(db.txnLegs).insert(LegRow(id: _newId(), txnId: id, pocketId: e.key, amountPaisa: e.value));
      }
      await updateSettings(SettingsCompanion(
        configured: const Value(true),
        shopName: Value(shopName.trim().isEmpty ? storedShopDefault : shopName.trim()),
      ));
    });
    return id;
  }

  /// true: the opening was still local and is now deleted (configured=false).
  /// false: it already synced; the caller must POST /api/transactions/{id}/void.
  Future<bool> undoOpeningLocal(String id) async {
    final row = await (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return false;
    await db.transaction(() async {
      await (db.delete(db.txnLegs)..where((l) => l.txnId.equals(id))).go();
      await (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();
      await updateSettings(const SettingsCompanion(configured: Value(false)));
    });
    return true;
  }

  /// Deletes synced (or permanently refused) rows in one transaction (web `purgeAccepted`).
  Future<void> purge({
    List<String> transactions = const [],
    List<String> legs = const [],
    List<String> people = const [],
    List<String> loans = const [],
    List<String> loanEvents = const [],
  }) =>
      db.transaction(() async {
        if (transactions.isNotEmpty) await (db.delete(db.transactions)..where((t) => t.id.isIn(transactions))).go();
        // A তথ্য row leaves the outbox with its transaction (sync-protocol §6).
        if (transactions.isNotEmpty) await (db.delete(db.txnInfo)..where((i) => i.txnId.isIn(transactions))).go();
        if (legs.isNotEmpty) await (db.delete(db.txnLegs)..where((l) => l.id.isIn(legs))).go();
        if (people.isNotEmpty) await (db.delete(db.people)..where((p) => p.id.isIn(people))).go();
        if (loans.isNotEmpty) await (db.delete(db.loans)..where((l) => l.id.isIn(loans))).go();
        if (loanEvents.isNotEmpty) await (db.delete(db.loanEvents)..where((e) => e.id.isIn(loanEvents))).go();
      });

  /// Empties the phone after the shop's test reset (ADR-0024; web sync.ts `wipeLocal`): the outbox,
  /// queued photos and the cached ledger. The session and settings stay; Home asks for শুরুর হিসাব again.
  Future<void> wipeLocal() => db.transaction(() async {
        for (final table in <TableInfo>[db.transactions, db.txnLegs, db.people, db.loans, db.loanEvents, db.txnInfo, db.photos]) {
          await db.delete(table).go();
        }
        await updateSettings(const SettingsCompanion(cacheJson: Value(null), configured: Value(false)));
      });

  /// Rows the server refused as data_reset (written before the shop's reset): gone from every outbox table,
  /// a তথ্য row by its txn id and legs also by their txn id (web sync.ts `dropReset`).
  Future<void> dropReset(List<String> ids) async {
    if (ids.isEmpty) return;
    await db.transaction(() async {
      await (db.delete(db.transactions)..where((t) => t.id.isIn(ids))).go();
      await (db.delete(db.txnLegs)..where((l) => l.id.isIn(ids) | l.txnId.isIn(ids))).go();
      await (db.delete(db.people)..where((p) => p.id.isIn(ids))).go();
      await (db.delete(db.loans)..where((l) => l.id.isIn(ids))).go();
      await (db.delete(db.loanEvents)..where((e) => e.id.isIn(ids))).go();
      await (db.delete(db.txnInfo)..where((i) => i.txnId.isIn(ids))).go();
    });
  }

  // ---- reads ----

  /// txns + people + loans + loan_events (legs are not counted), as in the web's sync.ts.
  Future<int> countPending() async {
    final counts = await Future.wait([
      db.transactions.count().getSingle(),
      db.people.count().getSingle(),
      db.loans.count().getSingle(),
      db.loanEvents.count().getSingle(),
    ]);
    return counts.fold<int>(0, (a, b) => a + b);
  }

  /// Rows come in primary-key (id) order, like Dexie's `toArray()` on the web,
  /// so the sync payload order matches the web's exactly.
  Future<LocalSnapshot> snapshot() async => LocalSnapshot(
        pocketIds: [for (final p in seedPockets) p.id],
        transactions: await (db.select(db.transactions)..orderBy([(t) => OrderingTerm.asc(t.id)])).get(),
        legs: await (db.select(db.txnLegs)..orderBy([(t) => OrderingTerm.asc(t.id)])).get(),
        loans: await (db.select(db.loans)..orderBy([(t) => OrderingTerm.asc(t.id)])).get(),
        events: await (db.select(db.loanEvents)..orderBy([(t) => OrderingTerm.asc(t.id)])).get(),
        people: await (db.select(db.people)..orderBy([(t) => OrderingTerm.asc(t.id)])).get(),
        info: await (db.select(db.txnInfo)..orderBy([(t) => OrderingTerm.asc(t.txnId)])).get(),
      );

  /// Fires on any change to the outbox, session or settings.
  Stream<void> changes() => db
      .tableUpdates(TableUpdateQuery.onAllTables(
          [db.transactions, db.txnLegs, db.people, db.loans, db.loanEvents, db.session, db.settings, db.txnInfo, db.photos]))
      .map((_) {});
}
