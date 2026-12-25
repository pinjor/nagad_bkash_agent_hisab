import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/features/entry/photo_source.dart';
import 'package:hisab360/features/entry/tothy_logic.dart';

import '../support/fake_http.dart';
import '../support/screen_harness.dart';

/// A real 1×1 PNG, so Image.memory can decode the thumbnails.
final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

class FakePhotoSource implements PhotoSource {
  int next = 1;
  @override
  Future<List<PickedPhoto>> camera() async => [PickedPhoto(bytes: _png, contentType: 'image/png')];
  @override
  Future<List<PickedPhoto>> gallery() async => [
        for (var i = 0; i < next; i++) PickedPhoto(bytes: _png, contentType: 'image/png'),
      ];
}

final _toggle = find.text('তথ্য যোগ করুন');
final _ownPhone = find.byKey(const Key('tothy-phone'));
final _name = find.byKey(const Key('tothy-name'));
final _address = find.byKey(const Key('tothy-address'));
final _entryPhone = find.byKey(const Key('entry-phone'));
final _amount = find.byKey(const Key('entry-amount'));
final _next = find.text('পরবর্তী');
final _save = find.byKey(const Key('entry-save'));
final _sheet = find.byKey(const Key('confirm-sheet'));
Finder _inSheet(Finder f) => find.descendant(of: _sheet, matching: f);
Finder _thumbs() => find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('tothy-thumb-'));

Future<void> _gallery(WidgetTester t, FakePhotoSource src, int n) async {
  src.next = n;
  await tapOn(t, find.text('গ্যালারি'));
  await settle(t);
}

void main() {
  late FakePhotoSource src;
  setUp(() => src = FakePhotoSource());

  testWidgets('section starts closed; তথ্য যোগ করুন opens it; /entry?info=1 starts open', (t) async {
    await pumpApp(t, location: '/entry', overrides: [photoSourceProvider.overrideWithValue(src)]);
    expect(_toggle, findsOneWidget);
    expect(_name, findsNothing);
    await tapOn(t, _toggle);
    expect(_name, findsOneWidget);
    expect(_address, findsOneWidget);
    expect(find.text('ছবি তুলুন'), findsOneWidget);
    await tapOn(t, _toggle);
    expect(_name, findsNothing);
  });

  testWidgets('/entry?info=1 starts with the section open', (t) async {
    await pumpApp(t, location: '/entry?info=1', overrides: [photoSourceProvider.overrideWithValue(src)]);
    expect(_name, findsOneWidget);
  });

  testWidgets('own phone field only for PHARMA and MOBILE', (t) async {
    await pumpApp(t, location: '/entry?info=1', online: false, overrides: [photoSourceProvider.overrideWithValue(src)]);
    expect(_ownPhone, findsNothing);
    await tapOn(t, find.text('ফার্মেসি'));
    expect(_ownPhone, findsOneWidget);
    await tapOn(t, find.text('মোবাইল'));
    expect(_ownPhone, findsOneWidget);
    await tapOn(t, find.text('বিকাশ'));
    expect(_ownPhone, findsNothing);
  });

  testWidgets('errors: empty name → নাম লিখুন; 7 photos → ছবি ৬টির বেশি না; bad own phone', (t) async {
    await pumpApp(t, location: '/entry?info=1', online: false, cache: sampleCache(pockets: {'CASH': 100000}), overrides: [photoSourceProvider.overrideWithValue(src)]);
    await typeInto(t, _entryPhone, '01711111111');
    await typeInto(t, _amount, '100');
    await tapOn(t, _next);
    await t.pumpAndSettle();
    expect(find.text('নাম লিখুন'), findsOneWidget);
    expect(_sheet, findsNothing);
    await typeInto(t, _name, 'করিম');
    await _gallery(t, src, 7);
    await tapOn(t, _next);
    await t.pumpAndSettle();
    expect(find.text('ছবি ৬টির বেশি না'), findsOneWidget);
    expect(_sheet, findsNothing);
    await tapOn(t, find.text('ফার্মেসি'));
    await typeInto(t, find.byKey(const Key('entry-item')), 'নাপা');
    await typeInto(t, find.byKey(const Key('entry-qty')), '১');
    await typeInto(t, _ownPhone, '0171');
    await tapOn(t, _next);
    await t.pumpAndSettle();
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
  });

  testWidgets('confirm sheet shows নাম and ছবি ২ টি when the section is filled', (t) async {
    await pumpApp(t, location: '/entry?info=1', online: false, cache: sampleCache(pockets: {'CASH': 100000}), overrides: [photoSourceProvider.overrideWithValue(src)]);
    await typeInto(t, _entryPhone, '01711111111');
    await typeInto(t, _amount, '100');
    await typeInto(t, _name, 'করিম');
    await _gallery(t, src, 2);
    await tapOn(t, _next);
    await t.pumpAndSettle();
    expect(_inSheet(find.text('নাম')), findsOneWidget);
    expect(_inSheet(find.text('করিম')), findsOneWidget);
    expect(_inSheet(find.text('ছবি')), findsOneWidget);
    expect(_inSheet(find.text('২ টি · এনআইডি, ছবি')), findsOneWidget);
    expect(_inSheet(find.text('গ্রাহকের ফোন')), findsNothing, reason: 'the entry phone is the customer phone');
  });

  testWidgets('saving with the section filled writes txn_info and 2 photos', (t) async {
    final h = await pumpApp(t, location: '/entry', online: false, cache: sampleCache(pockets: {'CASH': 100000}), overrides: [photoSourceProvider.overrideWithValue(src)]);
    await tapOn(t, find.text('বিকাশ'));
    await typeInto(t, _entryPhone, '01711111111');
    await typeInto(t, _amount, '100');
    await tapOn(t, _toggle);
    await typeInto(t, _name, ' করিম ');
    await typeInto(t, _address, 'ঢাকা');
    await _gallery(t, src, 2);
    await tapOn(t, find.byKey(const Key('tothy-kind-1')));
    await tapOn(t, _next);
    await t.pumpAndSettle();
    await tapOn(t, _save);
    await settle(t);
    final txn = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single;
    final info = (await t.runAsync(() => h.db.select(h.db.txnInfo).get()))!.single;
    expect(info.txnId, txn.id);
    expect((info.phone, info.name, info.address), ('01711111111', 'করিম', 'ঢাকা'));
    final photos = (await t.runAsync(() => h.db.select(h.db.photos).get()))!;
    expect(photos.map((p) => p.kind).toSet(), {'nid', 'birth'});
    expect(photos.every((p) => p.phone == '01711111111' && p.contentType == 'image/png'), isTrue);
    // the form resets, section closed again (it started closed)
    expect(_name, findsNothing);
  });

  testWidgets('saving with the section closed writes neither', (t) async {
    final h = await pumpApp(t, location: '/entry', online: false, cache: sampleCache(pockets: {'CASH': 100000}), overrides: [photoSourceProvider.overrideWithValue(src)]);
    await tapOn(t, _toggle);
    await typeInto(t, _name, 'করিম');
    await _gallery(t, src, 1);
    await tapOn(t, _toggle); // closed again: nothing of it is saved
    await typeInto(t, _entryPhone, '01711111111');
    await typeInto(t, _amount, '100');
    await tapOn(t, _next);
    await t.pumpAndSettle();
    expect(_inSheet(find.text('নাম')), findsNothing);
    await tapOn(t, _save);
    await settle(t);
    expect((await t.runAsync(() => h.db.select(h.db.transactions).get()))!, hasLength(1));
    expect((await t.runAsync(() => h.db.select(h.db.txnInfo).get()))!, isEmpty);
    expect((await t.runAsync(() => h.db.select(h.db.photos).get()))!, isEmpty);
  });

  testWidgets('PHARMA: the তথ্য phone is saved on the record, the entry keeps none', (t) async {
    final h = await pumpApp(t, location: '/entry?info=1', online: false, overrides: [photoSourceProvider.overrideWithValue(src)]);
    await tapOn(t, find.text('ফার্মেসি'));
    await typeInto(t, find.byKey(const Key('entry-item')), 'নাপা');
    await typeInto(t, find.byKey(const Key('entry-qty')), '১');
    await typeInto(t, _amount, '20');
    await typeInto(t, _ownPhone, '০১৭২২২২২২২২');
    await typeInto(t, _name, 'রহিম');
    await tapOn(t, _next);
    await t.pumpAndSettle();
    expect(_inSheet(find.text('গ্রাহকের ফোন')), findsOneWidget);
    await tapOn(t, _save);
    await settle(t);
    final txn = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single;
    expect(txn.phone, '');
    final info = (await t.runAsync(() => h.db.select(h.db.txnInfo).get()))!.single;
    expect(info.phone, '01722222222');
  });

  testWidgets('a known phone fills name and address and shows আগের ছবি আছে: ১ টি', (t) async {
    final h = await pumpApp(t, location: '/entry?info=1', overrides: [photoSourceProvider.overrideWithValue(src)]);
    h.http.routes['GET /api/customers/01711111111'] = const FakeReply(200, {
      'found': true,
      'phone': '01711111111',
      'name': 'করিম',
      'address': 'ঢাকা',
      'photo_count': 1,
      'photos': [],
    });
    await typeInto(t, _entryPhone, '01711111111');
    await settle(t);
    await t.pump();
    expect(t.widget<TextField>(_name).controller!.text, 'করিম');
    expect(t.widget<TextField>(_address).controller!.text, 'ঢাকা');
    expect(find.text('আগের ছবি আছে: ১ টি'), findsOneWidget);
  });

  testWidgets('offline, a phone in the cached records fills name and address', (t) async {
    final h = await pumpApp(t, location: '/entry?info=1', online: false, overrides: [photoSourceProvider.overrideWithValue(src)]);
    await t.runAsync(() => LocalStore(h.db).updateSettings(SettingsCompanion(
          infoJson: Value(jsonEncode([
            for (final (id, name, at) in [('old', 'পুরনো নাম', 1), ('new', 'সালমা', 2)])
              {
                'txn_id': id, 'date': '2026-12-25', 'created_at': at, 'txn_type': 'CASH_IN', 'amount_paisa': 100,
                'pocket_id': 'BKASH', 'status': 'active', 'phone': '01733333333', 'name': name, 'address': 'খুলনা',
                'remarks': '', 'writer': '', 'photo_count': 1,
              },
          ])),
        )));
    await typeInto(t, _entryPhone, '01733333333');
    await settle(t);
    await t.pump();
    expect(t.widget<TextField>(_name).controller!.text, 'সালমা');
    expect(t.widget<TextField>(_address).controller!.text, 'খুলনা');
    expect(find.text('আগের ছবি আছে: ১ টি'), findsOneWidget);
  });

  testWidgets('a photo over 2,000,000 bytes is refused with ছবি অনেক বড়', (t) async {
    final big = _BigSource();
    await pumpApp(t, location: '/entry?info=1', online: false, overrides: [photoSourceProvider.overrideWithValue(big)]);
    await tapOn(t, find.text('ছবি তুলুন'));
    await settle(t);
    expect(find.text('ছবি অনেক বড়'), findsOneWidget);
    expect(_thumbs(), findsNothing);
  });

  testWidgets('no overflow at 320 px with 6 thumbnails', (t) async {
    await pumpApp(t, location: '/entry?info=1', online: false, size: const Size(320, 640), overrides: [photoSourceProvider.overrideWithValue(src)]);
    await tapOn(t, find.text('ফার্মেসি'));
    await _gallery(t, src, 6);
    expect(_thumbs(), findsNWidgets(6));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  test('tothyError matches the web', () {
    const v = TothyValue(open: true, name: 'করিম');
    expect(tothyError(const TothyValue(), 'CASH'), isNull);
    expect(tothyError(const TothyValue(open: true), 'CASH'), 'নাম লিখুন');
    expect(tothyError(v, 'CASH'), isNull);
    expect(tothyError(v, 'PHARMA'), 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে');
    expect(tothyError(v.copyWith(phone: '01711111111'), 'PHARMA'), isNull);
    final seven = [for (var i = 0; i < 7; i++) TothyPhoto(kind: 'photo', bytes: Uint8List(1), contentType: 'image/jpeg')];
    expect(tothyError(v.copyWith(photos: seven), 'CASH'), 'ছবি ৬টির বেশি না');
    expect(nextKind('nid'), 'photo');
    expect(nextKind('other'), 'nid');
  });
}

class _BigSource implements PhotoSource {
  @override
  Future<List<PickedPhoto>> camera() async => [PickedPhoto(bytes: Uint8List(2000001), contentType: 'image/jpeg')];
  @override
  Future<List<PickedPhoto>> gallery() async => const [];
}
