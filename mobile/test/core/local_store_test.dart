import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';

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
    expect(s.theme, 'light', reason: 'লাইট is the default (ADR-0025)');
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

  test('queueEntry with info writes a txn_info row in the same transaction', () async {
    final id = await store.queueEntry(
      txnType: 'CASH_IN',
      pocketId: 'BKASH',
      amountPaisa: 10000,
      phone: '01711111111',
      info: const TxnInfoInput(phone: '01711111111', name: ' করিম ', address: 'ঢাকা', remarks: 'নতুন'),
    );
    final row = (await db.select(db.txnInfo).get()).single;
    final txn = (await store.snapshot()).transactions.single;
    expect(row.txnId, id);
    expect(row.phone, '01711111111');
    expect(row.name, 'করিম');
    expect(row.address, 'ঢাকা');
    expect(row.remarks, 'নতুন');
    expect(row.createdAt, txn.createdAt);
    expect(row.writer, 'মালিক');
  });

  test('queueEntry without info writes none', () async {
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 100);
    expect(await db.select(db.txnInfo).get(), isEmpty);
  });

  test('a failed txn_info write rolls back the entry too', () async {
    await db.into(db.txnInfo).insert(TxnInfoCompanion.insert(txnId: 'X', phone: '01722222222', name: 'আগে', createdAt: 1));
    final ids = ['X', 'leg-1'].iterator;
    final dup = LocalStore(db, newId: () => (ids..moveNext()).current);
    await expectLater(
      dup.queueEntry(
        txnType: 'CASH_IN',
        pocketId: 'CASH',
        amountPaisa: 100,
        info: const TxnInfoInput(phone: '01711111111', name: 'করিম', address: '', remarks: ''),
      ),
      throwsA(anything),
    );
    expect((await store.snapshot()).transactions, isEmpty);
    expect((await store.snapshot()).legs, isEmpty);
    expect((await db.select(db.txnInfo).get()).single.name, 'আগে');
  });

  test('queuePhotos stores each photo with its phone, kind and bytes', () async {
    await store.queuePhotos('01711111111', [
      (kind: 'nid', bytes: Uint8List.fromList([1, 2]), contentType: 'image/jpeg'),
      (kind: 'birth', bytes: Uint8List.fromList([3]), contentType: 'image/png'),
    ]);
    final rows = await db.select(db.photos).get();
    expect(rows.map((r) => r.kind).toSet(), {'nid', 'birth'});
    expect(rows.every((r) => r.phone == '01711111111'), isTrue);
    expect(rows.firstWhere((r) => r.kind == 'nid').bytes, [1, 2]);
    expect(rows.firstWhere((r) => r.kind == 'birth').contentType, 'image/png');
    expect(await store.countPendingPhotos(), 2);
    expect(await store.countPending(), 0, reason: 'photos are counted apart from ফোনে N');
  });

  test('v1 database opens as v4 with empty txn_info and photos tables and settings.info_json', () async {
    final dir = Directory.systemTemp.createTempSync('hisab-v1');
    final file = File('${dir.path}/v1.db');
    // Build a v1 file: the current schema minus the new tables, user_version 1.
    final raw = AppDatabase(NativeDatabase(file));
    await raw.customStatement('drop table txn_info');
    await raw.customStatement('drop table photos');
    await raw.customStatement('alter table settings drop column info_json');
    await raw.customStatement('alter table transactions drop column loan_id');
    await raw.customStatement('alter table transactions drop column loan_event_id');
    await raw.customStatement('alter table settings drop column theme');
    await raw.customStatement('alter table settings drop column lang');
    await raw.customStatement('alter table settings drop column lang_pending');
    await raw.customStatement('pragma user_version = 1');
    await raw.close();
    final v2 = AppDatabase(NativeDatabase(file));
    expect(await v2.select(v2.txnInfo).get(), isEmpty);
    expect(await v2.select(v2.photos).get(), isEmpty);
    expect((await LocalStore(v2).settings()).infoJson, isNull);
    final version = await v2.customSelect('pragma user_version').getSingle();
    expect(version.data.values.single, 5);
    await v2.close();
    dir.deleteSync(recursive: true);
  });

  test('v2 database opens as v4 with loan links on transactions (ADR-0017)', () async {
    final dir = Directory.systemTemp.createTempSync('hisab-v2');
    final file = File('${dir.path}/v2.db');
    final raw = AppDatabase(NativeDatabase(file));
    await raw.customStatement('alter table transactions drop column loan_id');
    await raw.customStatement('alter table transactions drop column loan_event_id');
    await raw.customStatement('alter table settings drop column theme');
    await raw.customStatement('alter table settings drop column lang');
    await raw.customStatement('alter table settings drop column lang_pending');
    await raw.customStatement('pragma user_version = 2');
    await raw.close();
    final v3 = AppDatabase(NativeDatabase(file));
    final store = LocalStore(v3);
    final personId = await store.queuePerson('করিম', '01711111111');
    final loanId = await store.queueLoan(personId: personId, direction: 'lend', principalPaisa: 500, pocketId: 'CASH');
    final money = await v3.select(v3.transactions).getSingle();
    expect(money.loanId, loanId);
    expect(money.loanEventId, isNull);
    final version = await v3.customSelect('pragma user_version').getSingle();
    expect(version.data.values.single, 5);
    await v3.close();
    dir.deleteSync(recursive: true);
  });

  test('v3 database opens as v4: settings keep their values and theme starts as light (ADR-0025)', () async {
    final dir = Directory.systemTemp.createTempSync('hisab-v3');
    final file = File('${dir.path}/v3.db');
    final raw = AppDatabase(NativeDatabase(file));
    await raw.customStatement("update settings set digits = 'en', shop_name = 'দোকান'");
    await raw.customStatement('alter table settings drop column theme');
    await raw.customStatement('alter table settings drop column lang');
    await raw.customStatement('alter table settings drop column lang_pending');
    await raw.customStatement('pragma user_version = 3');
    await raw.close();
    final v4 = AppDatabase(NativeDatabase(file));
    final settings = await LocalStore(v4).settings();
    expect(settings.digits, 'en');
    expect(settings.shopName, 'দোকান');
    expect(settings.theme, 'light');
    final version = await v4.customSelect('pragma user_version').getSingle();
    expect(version.data.values.single, 5);
    await v4.close();
    dir.deleteSync(recursive: true);
  });

  test('v4 database opens as v5: settings keep their values, lang is unset and nothing is pending (ADR-0026)', () async {
    final dir = Directory.systemTemp.createTempSync('hisab-v4');
    final file = File('${dir.path}/v4.db');
    final raw = AppDatabase(NativeDatabase(file));
    await raw.customStatement("update settings set digits = 'en', theme = 'dark'");
    await raw.customStatement('alter table settings drop column lang');
    await raw.customStatement('alter table settings drop column lang_pending');
    await raw.customStatement('pragma user_version = 4');
    await raw.close();
    final v5 = AppDatabase(NativeDatabase(file));
    final settings = await LocalStore(v5).settings();
    expect([settings.digits, settings.theme], ['en', 'dark']);
    expect(settings.lang, isNull);
    expect(settings.langPending, isFalse);
    final version = await v5.customSelect('pragma user_version').getSingle();
    expect(version.data.values.single, 5);
    await v5.close();
    dir.deleteSync(recursive: true);
  });
}
