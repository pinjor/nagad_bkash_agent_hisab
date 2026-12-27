@Tags(['live'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/api_error.dart';
import 'package:hisab360/core/api/hisab_api.dart';
import 'package:hisab360/core/auth/token_store.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/sync/sync_engine.dart';
import 'package:hisab360/features/auth/session_actions.dart';

/// The local backend only. Anything else is refused, so this can never touch production.
final _base = Uri.parse(Platform.environment['HISAB_LIVE_API'] ?? 'http://127.0.0.1:7011');

/// `KEY=value` lines of the repo's `.env`. The values are used, never printed.
Map<String, String> _env() {
  final out = <String, String>{};
  for (final line in File('../.env').readAsLinesSync()) {
    final i = line.indexOf('=');
    if (line.trimLeft().startsWith('#') || i < 1) continue;
    var v = line.substring(i + 1).trim();
    if (v.length >= 2 && (v.startsWith('"') && v.endsWith('"') || v.startsWith("'") && v.endsWith("'"))) {
      v = v.substring(1, v.length - 1);
    }
    out[line.substring(0, i).trim()] = v;
  }
  return out;
}

void main() {
  test('login, opening, entry, person, loan, repayment and report round trip', () async {
    expect(['127.0.0.1', 'localhost'], contains(_base.host), reason: 'live tests run against the local backend only');
    final env = _env();
    final phone = env['OPENING_PHONE'] ?? '';
    final pin = env['OPENING_PIN'] ?? '';
    expect(phone.isNotEmpty && pin.isNotEmpty, isTrue, reason: 'OPENING_PHONE / OPENING_PIN missing in .env');

    final db = AppDatabase.memory();
    addTearDown(db.close);
    final store = LocalStore(db);
    final tokens = MemoryTokenStore();
    final api = HisabApi(
      Dio(BaseOptions(baseUrl: _base.toString(), contentType: Headers.jsonContentType)),
      tokens,
    );
    final engine = SyncEngine(store: store, api: api);

    Future<void> sync() async {
      final out = await engine.syncPending();
      expect(out.rejected, isEmpty);
      expect(out.pending, 0);
      expect(await store.countPending(), 0);
    }

    Future<List<String>> newTxnIds() async => [for (final t in (await store.snapshot()).transactions) t.id];

    // 1. log in
    await saveLogin(store, await api.login(phone, pin));

    // 2. opening first when the shop is new (the server doesn't count it in its running total, KI-05)
    if (!(await api.balances()).configured) {
      await store.saveOpening({'CASH': 100000}, 'আমার দোকান');
      await sync();
    }
    final before = await engine.refresh();

    // 3. an entry and a person
    final stamp = DateTime.now().millisecondsSinceEpoch;
    await store.queueEntry(txnType: 'CASH_IN', pocketId: 'CASH', amountPaisa: 10000, phone: '01711111111');
    final personId = await store.queuePerson('লাইভ টেস্ট $stamp', '');
    final ids = await newTxnIds();
    await sync();

    // 4. a loan to that person
    final loanId = await store.queueLoan(personId: personId, direction: 'lend', principalPaisa: 5000, pocketId: 'CASH');
    ids.addAll(await newTxnIds());
    await sync();

    // 5. a repayment
    await store.queueRepayment(loanId: loanId, amountPaisa: 2000, pocketId: 'CASH', direction: 'lend');
    ids.addAll(await newTxnIds());
    await sync();

    // 7. the server's balances moved by exactly these rows
    final after = await engine.refresh();
    expect(after.pockets['CASH']! - before.pockets['CASH']!, 10000 - 5000 + 2000);
    expect(after.lendOpen - before.lendOpen, 5000 - 2000);
    expect(after.people.any((p) => p.id == personId), isTrue);
    expect(after.loans.where((l) => l.id == loanId).single.remainingPaisa, 3000);

    // 8. today's report has every new row
    final days = await api.reportDays(range: 'today');
    final reported = {for (final d in days) for (final l in d.lines) l.id};
    expect(ids, hasLength(3));
    expect(reported, containsAll(ids));

    // 9. logging out ends the token
    await performLogout(api, store);
    expect(await store.session(), isNull);
    await expectLater(api.balances(), throwsA(isA<ApiError>().having((e) => e.status, 'status', 401)));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('তথ্য: entry with info and a photo round trip; staff gets 403', () async {
    expect(['127.0.0.1', 'localhost'], contains(_base.host), reason: 'live tests run against the local backend only');
    final env = _env();
    final phone = env['OPENING_PHONE'] ?? '';
    final pin = env['OPENING_PIN'] ?? '';
    expect(phone.isNotEmpty && pin.isNotEmpty, isTrue, reason: 'OPENING_PHONE / OPENING_PIN missing in .env');

    final db = AppDatabase.memory();
    addTearDown(db.close);
    final store = LocalStore(db);
    Dio dio() => Dio(BaseOptions(baseUrl: _base.toString(), contentType: Headers.jsonContentType));
    final api = HisabApi(dio(), MemoryTokenStore());
    final engine = SyncEngine(store: store, api: api);
    await saveLogin(store, await api.login(phone, pin));
    if (!(await api.balances()).configured) {
      await store.saveOpening({'CASH': 100000}, 'আমার দোকান');
      await engine.syncPending();
    }

    // a dummy customer phone (AGENTS.md); the name is unique per run
    const customer = '01733333333';
    final name = 'লাইভ তথ্য ${DateTime.now().millisecondsSinceEpoch}';
    final txnId = await store.queueEntry(
      txnType: 'CASH_IN',
      pocketId: 'BKASH',
      amountPaisa: 10000,
      phone: customer,
      info: TxnInfoInput(phone: customer, name: name, address: 'ঢাকা'),
    );
    final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4, 0xff, 0xd9]);
    await store.queuePhotos(customer, [(kind: 'nid', bytes: jpeg, contentType: 'image/jpeg')]);
    final photoId = (await store.pendingPhotos()).single.id;

    final out = await engine.syncPending();
    expect(out.rejected, isEmpty);
    expect(await store.countPending(), 0);
    expect(await store.countPendingPhotos(), 0, reason: 'the photo uploads right after the sync');

    final records = await api.info(q: name);
    final record = records.singleWhere((r) => r.txnId == txnId);
    expect((record.phone, record.name, record.address, record.amountPaisa, record.pocketId), (customer, name, 'ঢাকা', 10000, 'BKASH'));
    expect(record.photoCount, greaterThanOrEqualTo(1));

    final lookup = await api.customer(customer);
    expect(lookup.found, isTrue);
    expect(lookup.name, name);
    expect(lookup.photos.map((p) => p.id), contains(photoId));
    expect(await api.photoBytes(photoId), jpeg);

    // staff: a count, never photo ids or bytes (BR-36)
    final staffRow = (await api.employees()).firstWhere(
      (e) => e.phone.isNotEmpty && e.pin.isNotEmpty,
      orElse: () => throw StateError('add a staff member with a phone in the local shop first'),
    );
    final staff = HisabApi(dio(), MemoryTokenStore());
    await staff.login(staffRow.phone, staffRow.pin);
    final seen = await staff.customer(customer);
    expect(seen.photoCount, greaterThanOrEqualTo(1));
    expect(seen.photos, isEmpty);
    await expectLater(staff.photoBytes(photoId), throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)));
    await expectLater(staff.deletePhoto(photoId), throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)));
    await staff.logout();

    // the owner deletes the test photo; it is gone after
    await api.deletePhoto(photoId);
    await expectLater(api.photoBytes(photoId), throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)));
    await performLogout(api, store);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('কর্মচারী: the owner renames, switches off and back on; a switched-off login is refused', () async {
    expect(['127.0.0.1', 'localhost'], contains(_base.host), reason: 'live tests run against the local backend only');
    final env = _env();
    Dio dio() => Dio(BaseOptions(baseUrl: _base.toString(), contentType: Headers.jsonContentType));
    final owner = HisabApi(dio(), MemoryTokenStore());
    await owner.login(env['OPENING_PHONE'] ?? '', env['OPENING_PIN'] ?? '');
    final stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final phone = '019${stamp.substring(stamp.length - 8)}';
    const pin = '5858';
    final name = 'লাইভ $stamp';
    await owner.addEmployee(name: name, phone: phone, pin: pin);
    final added = (await owner.employees()).firstWhere((m) => m.phone == phone);
    expect(added.active, isTrue);

    final staff = HisabApi(dio(), MemoryTokenStore());
    await staff.login(phone, pin);
    await expectLater(staff.setEmployeeActive(added.id, false), throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)));
    await expectLater(staff.setEmployeeName(added.id, 'x'), throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)));

    expect(await owner.setEmployeeName(added.id, '$name ক'), '$name ক');
    await owner.setEmployeeActive(added.id, false);
    await expectLater(staff.employees(), throwsA(isA<ApiError>().having((e) => e.status, 'status', 401)),
        reason: 'switched off: the old session ends');
    await expectLater(HisabApi(dio(), MemoryTokenStore()).login(phone, pin), throwsA(isA<ApiError>()));
    expect((await owner.employees()).where((m) => m.id == added.id), isEmpty, reason: 'the plain list is active staff only');
    final off = (await owner.employees(all: true)).firstWhere((m) => m.id == added.id);
    expect(off.active, isFalse);
    expect(off.name, '$name ক');

    await owner.setEmployeeActive(added.id, true);
    final back = HisabApi(dio(), MemoryTokenStore());
    await back.login(phone, pin);
    await back.logout();
    await owner.setEmployeeActive(added.id, false); // leave the test member switched off
    await owner.logout();
  }, timeout: const Timeout(Duration(minutes: 1)));
}
