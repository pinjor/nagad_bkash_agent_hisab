import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/features/entry/photo_source.dart';
import 'package:hisab360/features/reports/tothy_list.dart';

import '../support/fake_http.dart';
import '../support/screen_harness.dart';

final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

Map<String, dynamic> _rec(String id, String name, String phone, {String status = 'active', int photos = 0, String type = 'CASH_IN', int created = 1766640000000}) => {
      'txn_id': id,
      'date': '2026-12-25',
      'created_at': created,
      'txn_type': type,
      'amount_paisa': 10000,
      'pocket_id': 'BKASH',
      'status': status,
      'phone': phone,
      'name': name,
      'address': 'ঢাকা',
      'remarks': '',
      'writer': 'মালিক',
      'photo_count': photos,
    };

InfoRecord _r(String id, int created, {bool pending = false}) =>
    InfoRecord.fromJson(_rec(id, id, '01711111111', created: created)).copyWith(pending: pending);

class _Gallery implements PhotoSource {
  @override
  Future<List<PickedPhoto>> camera() async => const [];
  @override
  Future<List<PickedPhoto>> gallery() async => [PickedPhoto(bytes: _png, contentType: 'image/png')];
}

final _tab = find.text('তথ্য');
bool _photoRequest(FakeHttp http) => http.requests.any((r) => r.method == 'GET' && r.path.startsWith('/api/photos/'));

Future<void> _openTab(WidgetTester t) async {
  await tapOn(t, _tab);
  await settle(t);
}

void main() {
  test('mergeInfo: pending first, de-duplicated by txnId', () {
    final server = [_r('s1', 100), _r('both', 300), _r('s2', 200)];
    final pending = [_r('p1', 50, pending: true), _r('both', 300, pending: true), _r('p2', 60, pending: true)];
    final rows = mergeInfo(server, pending);
    expect(rows.map((r) => r.txnId), ['p2', 'p1', 'both', 's2', 's1']);
    expect(rows.firstWhere((r) => r.txnId == 'both').pending, isFalse, reason: 'the server copy wins');
  });

  test('infoWindow and rowBadges match the web', () {
    expect(infoWindow('today', '2026-12-25'), (from: '2026-12-25', to: '2026-12-25'));
    expect(infoWindow('7', '2026-12-25'), (from: '2026-12-19', to: '2026-12-25'));
    expect(infoWindow('30', '2026-12-25'), (from: '2026-11-26', to: '2026-12-25'));
    final r = InfoRecord.fromJson(_rec('a', 'ক', '01711111111', status: 'void')).copyWith(pending: true);
    expect(rowBadges(r, {'01711111111'}), ['বাতিল', 'ফোনে আছে', 'ছবি পাঠানো বাকি']);
    expect(rowBadges(r.copyWith(pending: false), {}), ['বাতিল']);
  });

  testWidgets('the তথ্য pane lists records with বাতিল and ছবি পাঠানো বাকি badges', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = FakeReply(200, {
      'from': '2026-11-26',
      'to': '2026-12-25',
      'records': [
        _rec('t1', 'করিম', '01711111111', status: 'void', photos: 2),
      ],
    });
    await t.runAsync(() async {
      final store = LocalStore(h.db);
      await store.queueEntry(
        txnType: 'CASH_OUT',
        pocketId: 'NAGAD',
        amountPaisa: 5000,
        phone: '01722222222',
        info: const TxnInfoInput(phone: '01722222222', name: 'রহিম'),
      );
      await store.queuePhotos('01722222222', [(kind: 'nid', bytes: _png, contentType: 'image/png')]);
    });
    await _openTab(t);
    expect(find.text('করিম'), findsOneWidget);
    expect(find.text('রহিম'), findsOneWidget);
    expect(find.text('বাতিল'), findsOneWidget);
    expect(find.text('ফোনে আছে'), findsOneWidget);
    expect(find.text('ছবি পাঠানো বাকি'), findsOneWidget);
    expect(find.text('ছবি ২ টি'), findsOneWidget);
    expect(find.text('২টি তথ্য'), findsOneWidget);
  });

  testWidgets('an empty list shows এখনো কোনো তথ্য নেই', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = const FakeReply(200, {'from': 'a', 'to': 'b', 'records': []});
    await _openTab(t);
    expect(find.text('এখনো কোনো তথ্য নেই'), findsOneWidget);
  });

  testWidgets('offline, the list comes from the last fetched copy', (t) async {
    final h = await pumpApp(t, location: '/reports', online: false);
    await t.runAsync(() => LocalStore(h.db).updateSettings(SettingsCompanion(
          infoJson: Value(jsonEncode([_rec('t9', 'সালমা', '01733333333', created: DateTime.now().millisecondsSinceEpoch)])),
        )));
    await _openTab(t);
    expect(find.text('সালমা'), findsOneWidget);
    expect(find.text('অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।'), findsOneWidget);
  });

  testWidgets('a fetched list is saved for offline use', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = FakeReply(200, {
      'from': 'a',
      'to': 'b',
      'records': [_rec('t1', 'করিম', '01711111111')],
    });
    await _openTab(t);
    final saved = (await t.runAsync(() => LocalStore(h.db).settings()))!.infoJson;
    expect((jsonDecode(saved!) as List).single['txn_id'], 't1');
  });

  testWidgets('the FAB opens /entry?info=1 with the section open', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = const FakeReply(200, {'from': 'a', 'to': 'b', 'records': []});
    await _openTab(t);
    await tapOn(t, find.byKey(const Key('tothy-fab')));
    await settle(t);
    expect(find.byKey(const Key('tothy-name')), findsOneWidget);
  });

  testWidgets('owner detail shows photo tiles and delete asks first', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = FakeReply(200, {
      'from': 'a',
      'to': 'b',
      'records': [_rec('t1', 'করিম', '01711111111', photos: 1)],
    });
    h.http.routes['GET /api/customers/01711111111'] = const FakeReply(200, {
      'found': true,
      'phone': '01711111111',
      'name': 'করিম',
      'address': 'ঢাকা',
      'photo_count': 1,
      'photos': [
        {'id': 'p1', 'kind': 'nid', 'created_at': 1},
      ],
    });
    h.http.routes['GET /api/photos/p1'] = FakeReply(200, _png);
    h.http.routes['DELETE /api/photos/p1'] = const FakeReply(200, {'ok': true});
    await _openTab(t);
    await tapOn(t, find.text('করিম'));
    await settle(t);
    expect(find.text('ঢাকা'), findsOneWidget);
    expect(find.text('লিখেছেন'), findsOneWidget);
    final tile = find.byKey(const Key('tothy-photo-p1'));
    expect(tile, findsOneWidget);
    await tapOn(t, tile);
    await t.pumpAndSettle();
    await tapOn(t, find.text('মুছুন'));
    await t.pumpAndSettle();
    expect(find.text('ছবিটি মুছবেন?'), findsOneWidget);
    expect(h.http.calls('DELETE /api/photos/p1'), 0, reason: 'nothing is deleted before the confirm');
    await tapOn(t, find.byKey(const Key('photo-delete-confirm')));
    await settle(t);
    expect(h.http.calls('DELETE /api/photos/p1'), 1);
  });

  testWidgets('the detail header says গ্রাহকের তথ্যসহ হিসাব, not the রিপোর্ট note', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = FakeReply(200, {
      'from': 'a',
      'to': 'b',
      'records': [_rec('t1', 'করিম', '01711111111')],
    });
    await _openTab(t);
    expect(find.text('দিনের হিসাব দেখুন'), findsOneWidget);
    await tapOn(t, find.text('করিম'));
    await settle(t);
    expect(find.text('গ্রাহকের তথ্যসহ হিসাব'), findsOneWidget);
    expect(find.text('দিনের হিসাব দেখুন'), findsNothing);
  });

  testWidgets('staff detail shows ছবি N টি · শুধু মালিক দেখতে পারেন and makes no photo request', (t) async {
    final h = await pumpApp(t, location: '/reports', role: 'employee');
    h.http.routes['GET /api/info'] = FakeReply(200, {
      'from': 'a',
      'to': 'b',
      'records': [_rec('t1', 'করিম', '01711111111', photos: 2)],
    });
    // Even if a server sent ids, the app must not ask for the bytes as staff.
    h.http.routes['GET /api/customers/01711111111'] = const FakeReply(200, {
      'found': true,
      'phone': '01711111111',
      'name': 'করিম',
      'address': '',
      'photo_count': 2,
      'photos': [
        {'id': 'p1', 'kind': 'nid', 'created_at': 1},
      ],
    });
    h.http.routes['GET /api/photos/p1'] = FakeReply(200, _png);
    await _openTab(t);
    await tapOn(t, find.text('করিম'));
    await settle(t);
    expect(find.text('ছবি ২ টি · শুধু মালিক দেখতে পারেন'), findsOneWidget);
    expect(find.byKey(const Key('tothy-photo-p1')), findsNothing);
    expect(_photoRequest(h.http), isFalse);
    expect(find.text('ছবি যোগ করুন'), findsOneWidget);
  });

  testWidgets('ছবি যোগ করুন queues the photo for the record phone', (t) async {
    final h = await pumpApp(t, location: '/reports', online: false, overrides: [photoSourceProvider.overrideWithValue(_Gallery())]);
    await t.runAsync(() => LocalStore(h.db).updateSettings(SettingsCompanion(
          infoJson: Value(jsonEncode([_rec('t9', 'সালমা', '01733333333', created: DateTime.now().millisecondsSinceEpoch)])),
        )));
    await _openTab(t);
    await tapOn(t, find.text('সালমা'));
    await settle(t);
    await tapOn(t, find.text('ছবি যোগ করুন'));
    await settle(t);
    final photos = (await t.runAsync(() => h.db.select(h.db.photos).get()))!;
    expect(photos.single.phone, '01733333333');
    expect(find.text('১টি ছবি যোগ হয়েছে'), findsOneWidget);
  });

  testWidgets('search narrows by name and by phone digits', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = FakeReply(200, {
      'from': 'a',
      'to': 'b',
      'records': [_rec('t1', 'করিম', '01711111111'), _rec('t2', 'রহিম', '01722222222')],
    });
    await _openTab(t);
    final search = find.byKey(const Key('tothy-search'));
    await typeInto(t, search, 'করি');
    await t.pump(const Duration(milliseconds: 400));
    await settle(t);
    expect(find.text('করিম'), findsOneWidget);
    expect(find.text('রহিম'), findsNothing);
    await typeInto(t, search, '০১৭২২');
    await t.pump(const Duration(milliseconds: 400));
    await settle(t);
    expect(find.text('করিম'), findsNothing);
    expect(find.text('রহিম'), findsOneWidget);
    expect(h.http.requests.last.queryParameters['q'], '01722');
  });

  testWidgets('no overflow at 320 px', (t) async {
    final h = await pumpApp(t, location: '/reports', size: const Size(320, 640));
    h.http.routes['GET /api/info'] = FakeReply(200, {
      'from': 'a',
      'to': 'b',
      'records': [
        _rec('t1', 'অনেক লম্বা একটা নাম যেটা এক লাইনে ধরবে না', '01711111111', status: 'void', photos: 6, type: 'CASH_OUT'),
      ],
    });
    await t.runAsync(() => LocalStore(h.db).queuePhotos('01711111111', [(kind: 'nid', bytes: _png, contentType: 'image/png')]));
    await _openTab(t);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await tapOn(t, find.textContaining('অনেক লম্বা').first);
    await settle(t);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
