import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/dates.dart';

import '../support/app_harness.dart';
import '../support/screen_harness.dart';

const _karim = CachedPerson(id: 'p1', name: 'করিম', phone: '01711111111', writer: 'মালিক');

final _person = find.byKey(const Key('khata-person'));
final _amount = find.byKey(const Key('khata-amount'));
final _next = find.text('পরবর্তী');
final _save = find.byKey(const Key('khata-save'));

/// MM/DD/YYYY, as the web's date input shows it.
String _shown(String ymd) => '${ymd.substring(5, 7)}/${ymd.substring(8, 10)}/${ymd.substring(0, 4)}';

Future<Harness> _open(WidgetTester t, {int cash = 100000, bool online = true}) async {
  final h = await pumpApp(t,
      location: '/people', online: online, cache: sampleCache(pockets: {'CASH': cash}, people: [_karim]));
  await settle(t);
  await tapOn(t, find.text('নতুন লিখি'));
  await t.pumpAndSettle();
  return h;
}

final _sheet = find.byKey(const Key('confirm-sheet'));
Finder _inSheet(String text) => find.descendant(of: _sheet, matching: find.text(text));

Future<void> _pick(WidgetTester t, String name) async {
  await tapOn(t, _person);
  await t.pumpAndSettle();
  await t.tap(find.text(name).last);
  await t.pumpAndSettle();
}

Future<void> _toSummary(WidgetTester t, {String amount = '500'}) async {
  await _pick(t, 'করিম');
  await typeInto(t, _amount, amount);
  await tapOn(t, _next);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('khata opens on খাতা দেখি; নতুন লিখি shows the loan form', (t) async {
    await pumpApp(t, location: '/people', cache: sampleCache(people: [_karim]));
    await settle(t);
    expect(find.text('ধার দিয়েছি'), findsNothing);
    expect(find.text('করিম'), findsOneWidget);
    await tapOn(t, find.text('নতুন লিখি'));
    await t.pumpAndSettle();
    expect(find.text('নতুন লিখি'), findsOneWidget);
    expect(find.text('খাতা দেখি'), findsOneWidget);
    expect(find.text('ধার দিয়েছি'), findsOneWidget);
    expect(find.text('নাম বেছে নিন'), findsOneWidget);
    await tapOn(t, find.text('খাতা দেখি'));
    expect(find.text('ধার দিয়েছি'), findsNothing);
    await tapOn(t, find.text('নতুন লিখি'));
    expect(find.text('ধার দিয়েছি'), findsOneWidget);
  });

  testWidgets('borrow hides ফ্লেক্সিলোড and moves a FLEXI pick to cash', (t) async {
    await _open(t);
    expect(find.text('ফার্মেসি'), findsNothing);
    expect(find.text('মোবাইল'), findsNothing);
    await tapOn(t, find.text('ফ্লেক্সিলোড'));
    await tapOn(t, find.text('ধার নিয়েছি'));
    expect(find.text('ফ্লেক্সিলোড'), findsNothing);
    await _toSummary(t);
    expect(_inSheet('হাতে নগদ'), findsOneWidget);
    expect(_inSheet('ধার নিয়েছি'), findsWidgets);
  });

  testWidgets('new person: empty name ignored, bad phone message, success selects and shows popup', (t) async {
    final h = await _open(t);
    await tapOn(t, find.text('নতুন নাম'));
    await t.pumpAndSettle();
    expect(find.text('যার সঙ্গে ধার রাখবেন, তার নাম দিন। ফোন না থাকলে খালি রাখুন।'), findsOneWidget);
    await tapOn(t, find.text('খাতায় যোগ করুন'));
    await settle(t);
    expect(find.text('খাতায় যোগ করুন'), findsOneWidget);
    expect((await t.runAsync(() => h.db.select(h.db.people).get()))!, isEmpty);
    await typeInto(t, find.byKey(const Key('person-name')), '  সুমন ');
    await typeInto(t, find.byKey(const Key('person-phone')), '০১৭২');
    expect(find.text('0172'), findsOneWidget);
    await tapOn(t, find.text('খাতায় যোগ করুন'));
    await settle(t);
    expect(find.text('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'), findsOneWidget);
    await typeInto(t, find.byKey(const Key('person-phone')), '01722222222');
    await tapOn(t, find.text('খাতায় যোগ করুন'));
    await settle(t);
    final people = (await t.runAsync(() => h.db.select(h.db.people).get()))!;
    expect(people.single.name, 'সুমন');
    expect(people.single.phone, '01722222222');
    expect(find.text('খাতায় যোগ হয়েছে'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2600)); // the saved toast closes itself
    await t.pumpAndSettle();
    expect(find.descendant(of: _person, matching: find.text('সুমন')), findsOneWidget);
  });

  testWidgets('loan review errors in web order', (t) async {
    await _open(t, cash: 30000);
    await typeInto(t, _amount, 'abc');
    await tapOn(t, _next);
    expect(find.text('সঠিক টাকা লিখুন'), findsOneWidget);
    await typeInto(t, _amount, '100');
    await tapOn(t, _next);
    expect(find.text('আগে নাম বেছে নিন'), findsOneWidget);
    await _pick(t, 'করিম');
    await typeInto(t, _amount, '');
    await tapOn(t, _next);
    expect(find.text('টাকার পরিমাণ দিন'), findsOneWidget);
    await typeInto(t, _amount, '301');
    await tapOn(t, _next);
    expect(find.text('ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না'), findsOneWidget);
    await tapOn(t, find.text('ধার নিয়েছি'));
    await tapOn(t, _next);
    expect(find.text('ধরন'), findsOneWidget);
  });

  testWidgets('due date defaults to tomorrow in Dhaka and can be cleared', (t) async {
    final h = await _open(t, online: false);
    final tomorrow = nextDhakaDay();
    expect(find.text('কবে ফেরত আশা করেন'), findsOneWidget);
    expect(find.text(_shown(tomorrow)), findsOneWidget);
    await tapOn(t, find.byTooltip('তারিখ মুছুন'));
    expect(find.text(_shown(tomorrow)), findsNothing);
    await _toSummary(t);
    expect(find.text('দিন ঠিক নেই'), findsOneWidget);
    await tapOn(t, _save);
    await settle(t);
    final loan = (await t.runAsync(() => h.db.select(h.db.loans).get()))!.single;
    expect(loan.dueAt, isNull);
  });

  testWidgets('confirm sheet rows; পেছনে keeps the form', (t) async {
    await _open(t);
    await _toSummary(t);
    expect(_inSheet('৳৫০০'), findsOneWidget);
    expect(_inSheet('ধার দিয়েছি'), findsWidgets);
    for (final row in ['ধরন', 'পকেট', 'কার কাছে', 'ফেরত', 'ব্যবহারযোগ্য ব্যালেন্স']) {
      expect(_inSheet(row), findsOneWidget, reason: row);
    }
    expect(_inSheet('হাতে নগদ'), findsOneWidget);
    expect(_inSheet('করিম'), findsOneWidget);
    expect(_inSheet(nextDhakaDay()), findsOneWidget);
    expect(_inSheet('৳ ১,০০০'), findsOneWidget);
    await tapOn(t, _inSheet('পেছনে'));
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(t.widget<TextField>(_amount).controller!.text, '500');
  });

  testWidgets('save writes loan, open event, txn and leg; switches to খাতা দেখি; popup', (t) async {
    final h = await _open(t);
    final syncsBefore = h.http.calls('POST /api/sync');
    await _toSummary(t);
    await tapOn(t, _save);
    await settle(t);
    final loan = (await t.runAsync(() => h.db.select(h.db.loans).get()))!.single;
    expect((loan.personId, loan.direction, loan.principalPaisa, loan.pocketId), ('p1', 'lend', 50000, 'CASH'));
    expect(loan.dueAt, dueStamp(nextDhakaDay()));
    final events = (await t.runAsync(() => h.db.select(h.db.loanEvents).get()))!;
    expect(events.single.type, 'open');
    final txn = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single;
    expect((txn.txnType, txn.party), ('LEND', 'করিম'));
    final leg = (await t.runAsync(() => h.db.select(h.db.txnLegs).get()))!.single;
    expect(leg.amountPaisa, -50000);
    expect(find.text('ধার সেভ হয়েছে'), findsOneWidget);
    expect(find.text('আমি দিয়েছি · ৳ ৫০০'), findsOneWidget);
    expect(h.http.calls('POST /api/sync'), greaterThan(syncsBefore));
    await t.pump(const Duration(milliseconds: 2600)); // the saved toast closes itself
    await t.pumpAndSettle();
    expect(find.text('ধার দিয়েছি'), findsNothing);
    await tapOn(t, find.text('নতুন লিখি'));
    expect(t.widget<TextField>(_amount).controller!.text, '');
  });

  testWidgets('double tap saves once', (t) async {
    final h = await _open(t);
    await _toSummary(t);
    h.http.delay = const Duration(milliseconds: 30);
    await t.ensureVisible(_save);
    await t.pump();
    await t.tap(_save);
    await t.tap(_save, warnIfMissed: false);
    await settle(t);
    h.http.delay = Duration.zero;
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 50));
      await settle(t);
    }
    expect((await t.runAsync(() => h.db.select(h.db.loans).get()))!, hasLength(1));
  });

  testWidgets('no overflow at 320 wide', (t) async {
    await pumpApp(t,
        location: '/people',
        size: const Size(320, 640),
        cache: sampleCache(pockets: {'CASH': 999999999900}, people: [
          const CachedPerson(id: 'p1', name: 'মোহাম্মদ আব্দুল করিম চৌধুরী', phone: '01711111111'),
        ]));
    await settle(t);
    await tapOn(t, find.text('নতুন লিখি'));
    await t.pumpAndSettle();
    await _pick(t, 'মোহাম্মদ আব্দুল করিম চৌধুরী');
    await typeInto(t, _amount, '9999999999');
    await tapOn(t, _next);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('পেছনে on the loan confirm sheet does not bring the keyboard back', (t) async {
    await _open(t);
    await _toSummary(t);
    await tapOn(t, _inSheet('পেছনে'));
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>(), isNull);
  });
}
