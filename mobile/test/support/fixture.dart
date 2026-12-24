import 'dart:convert';
import 'dart:io';

import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';

/// The shared web ↔ mobile parity cases. `flutter test` runs from `mobile/`.
Map<String, dynamic> loadFixture() {
  final file = File('../docs/reference/fixtures/parity-cases.json');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

/// Cases of one fixture section, typed as maps.
List<Map<String, dynamic>> fixtureCases(String section) =>
    (loadFixture()[section] as List).cast<Map<String, dynamic>>();

// ---- fixture JSON → app types (used by ledger and sync tests) ----

TxnRow txnFromFixture(Map<String, dynamic> t) => TxnRow(
      id: t['id'] as String,
      txnType: t['txn_type'] as String,
      amountPaisa: t['amount_paisa'] as int,
      date: t['date'] as String,
      status: (t['status'] as String?) ?? 'active',
      createdAt: (t['created_at'] as int?) ?? 0,
      updatedAt: (t['created_at'] as int?) ?? 0,
      deviceId: 'fixture',
      synced: false,
      version: 1,
      deleted: false,
      phone: (t['phone'] as String?) ?? '',
      party: (t['party'] as String?) ?? '',
      writer: (t['writer'] as String?) ?? '',
    );

LegRow legFromFixture(Map<String, dynamic> l, int i) => LegRow(
      id: (l['id'] as String?) ?? 'leg-$i',
      txnId: l['txn_id'] as String,
      pocketId: l['pocket_id'] as String,
      amountPaisa: l['amount_paisa'] as int,
    );

LoanRow loanFromFixture(Map<String, dynamic> l) => LoanRow(
      id: l['id'] as String,
      personId: l['person_id'] as String,
      direction: l['direction'] as String,
      principalPaisa: l['principal_paisa'] as int,
      pocketId: l['pocket_id'] as String,
      openedAt: l['opened_at'] as int,
      dueAt: l['due_at'] as int?,
      status: (l['status'] as String?) ?? 'open',
      synced: false,
      writer: (l['writer'] as String?) ?? '',
    );

LoanEventRow eventFromFixture(Map<String, dynamic> e) => LoanEventRow(
      id: e['id'] as String,
      loanId: e['loan_id'] as String,
      type: e['type'] as String,
      amountPaisa: e['amount_paisa'] as int,
      at: e['at'] as int,
      note: e['note'] as String?,
      synced: false,
      writer: (e['writer'] as String?) ?? '',
    );

List<Map<String, dynamic>> _maps(Object? v) => ((v as List?) ?? const []).cast<Map<String, dynamic>>();

LocalSnapshot snapshotFromFixture(Map<String, dynamic> local) {
  final legs = _maps(local['legs']);
  return LocalSnapshot(
    pocketIds: ((local['pockets'] as List?) ?? const []).cast<String>(),
    transactions: _maps(local['transactions']).map(txnFromFixture).toList(),
    legs: [for (var i = 0; i < legs.length; i++) legFromFixture(legs[i], i)],
    loans: _maps(local['loans']).map(loanFromFixture).toList(),
    events: _maps(local['events']).map(eventFromFixture).toList(),
    people: const [],
  );
}

LedgerCache? cacheFromFixture(Object? base) =>
    base == null ? null : LedgerCache.fromJson((base as Map).cast<String, dynamic>());
