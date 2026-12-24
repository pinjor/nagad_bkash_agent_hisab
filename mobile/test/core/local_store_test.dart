import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/pockets.dart';

void main() {
  late AppDatabase db;
  late LocalStore store;

  const session = SessionRow(
    id: 'main',
    role: 'admin',
    userId: 'u1',
    shopId: 's1',
    name: '  মালিক  ',
    phone: '01711111111',
    shopName: 'দোকান',
    deviceId: 'dev-1',
  );

  setUp(() async {
    db = AppDatabase.memory();
    store = LocalStore(db);
    await store.saveSession(session);
  });
  tearDown(() => db.close());

  test('seedPockets match the web order', () {
    expect(seedPockets.map((p) => p.id), ['CASH', 'BKASH', 'NAGAD', 'ROCKET', 'FLEXI', 'PHARMA', 'MOBILE']);
    expect(seedPockets.first.nameBn, 'হাতে নগদ');
    expect(seedPockets[2].color, 'nagad');
  });

  test('settings defaults match the web initialize()', () async {
    final s = await store.settings();
    expect(s.shopName, 'আমার দোকান');
    expect(s.digits, 'bn');
    expect(s.configured, isFalse);
  });

  test('queueEntry CASH_OUT writes one leg with negative amount', () async {
    final id = await store.queueEntry(txnType: 'CASH_OUT', pocketId: 'CASH', amountPaisa: 50000, phone: '01722222222');
    final snap = await store.snapshot();
    final txn = snap.transactions.single;
    expect(txn.id, id);
    expect(txn.date, dhakaToday());
    expect(txn.synced, isFalse);
    expect(txn.status, 'active');
    expect(txn.writer, 'মালিক');
    expect(txn.deviceId, 'dev-1');
    expect(txn.phone, '01722222222');
    expect(snap.legs.map((l) => (l.pocketId, l.amountPaisa)), [('CASH', -50000)]);
  });

  test('queueEntry CASH_IN writes a positive leg', () async {
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'BKASH', amountPaisa: 1250);
    final snap = await store.snapshot();
    expect(snap.legs.map((l) => (l.pocketId, l.amountPaisa)), [('BKASH', 1250)]);
  });

  test('queueEntry with pocketTo writes -amount and +amount legs', () async {
    await store.queueEntry(txnType: 'TRANSFER', pocketId: 'CASH', amountPaisa: 700, pocketTo: 'BKASH');
    final legs = (await store.snapshot()).legs.map((l) => (l.pocketId, l.amountPaisa)).toSet();
    expect(legs, {('CASH', -700), ('BKASH', 700)});
  });

  test('queueLoan lend writes loan, open event, LEND txn and leg -principal', () async {
    final personId = await store.queuePerson(' করিম ', ' 01733333333 ');
    final loanId = await store.queueLoan(personId: personId, direction: 'lend', principalPaisa: 100000, pocketId: 'CASH', dueAt: 123);
    final snap = await store.snapshot();
    expect(snap.people.single.name, 'করিম');
    expect(snap.people.single.phone, '01733333333');
    expect(snap.loans.single.id, loanId);
    expect(snap.loans.single.status, 'open');
    expect(snap.loans.single.dueAt, 123);
    expect(snap.events.single.type, 'open');
    expect(snap.events.single.amountPaisa, 100000);
    expect(snap.transactions.single.txnType, 'LEND');
    expect(snap.transactions.single.party, 'করিম');
    expect(snap.legs.single.amountPaisa, -100000);
  });

  test('queueLoan borrow takes the party name from cached people', () async {
    await store.updateSettings(SettingsCompanion(
      cacheJson: Value(jsonEncode({
        'people': [
          {'id': 'p-cached', 'name': 'রহিম', 'phone': ''},
        ],
        'loans': [],
      })),
    ));
    await store.queueLoan(personId: 'p-cached', direction: 'borrow', principalPaisa: 500, pocketId: 'NAGAD');
    final snap = await store.snapshot();
    expect(snap.transactions.single.txnType, 'BORROW');
    expect(snap.transactions.single.party, 'রহিম');
    expect(snap.legs.single.amountPaisa, 500);
  });

  test('queueLoan is atomic', () async {
    // The 4th id the store asks for (the leg) collides with an existing leg.
    var n = 0;
    final ids = ['loan-1', 'event-1', 'txn-1', 'dup-leg'];
    final atomicStore = LocalStore(db, newId: () => ids[n++ % ids.length]);
    await db.into(db.txnLegs).insert(const LegRow(id: 'dup-leg', txnId: 'other', pocketId: 'CASH', amountPaisa: 1));
    final before = await store.countPending();
    await expectLater(
      atomicStore.queueLoan(personId: 'nobody', direction: 'lend', principalPaisa: 100, pocketId: 'CASH'),
      throwsA(anything),
    );
    expect(await store.countPending(), before);
    expect((await store.snapshot()).legs.single.id, 'dup-leg');
  });

  test('queueRepayment borrow writes REPAY_OUT and leg -amount', () async {
    final personId = await store.queuePerson('করিম', '');
    final loanId = await store.queueLoan(personId: personId, direction: 'borrow', principalPaisa: 9000, pocketId: 'CASH');
    await store.queueRepayment(loanId: loanId, amountPaisa: 4000, pocketId: 'CASH', direction: 'borrow');
    final snap = await store.snapshot();
    final repay = snap.transactions.firstWhere((t) => t.txnType == 'REPAY_OUT');
    expect(repay.amountPaisa, 4000);
    expect(repay.party, 'করিম');
    expect(snap.legs.firstWhere((l) => l.txnId == repay.id).amountPaisa, -4000);
    expect(snap.events.where((e) => e.type == 'repayment').single.amountPaisa, 4000);
  });

  test('queueRepayment lend on a cached loan uses the cached person name', () async {
    await store.updateSettings(SettingsCompanion(
      cacheJson: Value(jsonEncode({
        'people': [],
        'loans': [
          {'id': 'L1', 'person_id': 'p9', 'person_name': 'সালাম'},
        ],
      })),
    ));
    await store.queueRepayment(loanId: 'L1', amountPaisa: 300, pocketId: 'BKASH', direction: 'lend');
    final snap = await store.snapshot();
    expect(snap.transactions.single.txnType, 'REPAY_IN');
    expect(snap.transactions.single.party, 'সালাম');
    expect(snap.legs.single.amountPaisa, 300);
  });

  test('saveOpening sets configured and writes one leg per pocket; undoOpeningLocal removes it', () async {
    final id = await store.saveOpening({'CASH': 100000, 'BKASH': 50000}, '  ');
    var s = await store.settings();
    expect(s.configured, isTrue);
    expect(s.shopName, 'আমার দোকান');
    var snap = await store.snapshot();
    expect(snap.transactions.single.txnType, 'OPENING');
    expect(snap.transactions.single.amountPaisa, 150000);
    expect(snap.legs.length, 2);

    expect(await store.undoOpeningLocal(id), isTrue);
    snap = await store.snapshot();
    expect(snap.transactions, isEmpty);
    expect(snap.legs, isEmpty);
    s = await store.settings();
    expect(s.configured, isFalse);
  });

  test('undoOpeningLocal returns false when the txn is no longer local', () async {
    expect(await store.undoOpeningLocal('synced-id'), isFalse);
  });

  test('countPending counts txns + people + loans + loan_events (not legs)', () async {
    final personId = await store.queuePerson('করিম', '');
    await store.queueLoan(personId: personId, direction: 'lend', principalPaisa: 100, pocketId: 'CASH');
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 1, pocketTo: 'BKASH');
    // 1 person + 1 loan + 1 event + 2 txns = 5 (3 legs not counted)
    expect(await store.countPending(), 5);
  });

  test('clearSession keeps the outbox', () async {
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 1);
    await store.clearSession();
    expect(await store.session(), isNull);
    expect(await store.countPending(), 1);
  });

  test('without a session the writer is empty and a fresh device id is used', () async {
    await store.clearSession();
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 1);
    final txn = (await store.snapshot()).transactions.single;
    expect(txn.writer, '');
    expect(txn.deviceId, isNotEmpty);
  });

  test('changes() fires after a write', () async {
    final fired = store.changes().first;
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 1);
    await expectLater(fired, completes);
  });

  test('snapshot rows come in id order, like Dexie toArray()', () async {
    var n = 0;
    final ids = ['t-c', 'l-c', 't-a', 'l-a', 't-b', 'l-b'];
    final ordered = LocalStore(db, newId: () => ids[n++]);
    for (var i = 0; i < 3; i++) {
      await ordered.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 1);
    }
    final snap = await store.snapshot();
    expect(snap.transactions.map((t) => t.id), ['t-a', 't-b', 't-c']);
    expect(snap.legs.map((l) => l.id), ['l-a', 'l-b', 'l-c']);
  });
}
