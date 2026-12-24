import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/db/local_store.dart';

import '../support/app_harness.dart';
import '../support/screen_harness.dart';

const _karim = CachedPerson(id: 'p1', name: 'করিম', phone: '01711111111', writer: 'লিটন');
const _rahim = CachedPerson(id: 'p2', name: 'রহিম', phone: '', writer: '');

const _openLoan = CachedLoan(
  id: 'L1',
  personId: 'p1',
  personName: 'করিম',
  direction: 'lend',
  principalPaisa: 1000000,
  remainingPaisa: 500000,
  pocketId: 'BKASH',
  openedAt: '2026-12-24T10:27:00.000Z',
  dueAt: '2026-12-25T12:00:00.000Z',
  status: 'partial',
  writer: 'লিটন',
  events: [
    CachedLoanEvent(id: 'e1', type: 'open', amountPaisa: 1000000, at: '2026-12-24T10:27:00.000Z', writer: 'লিটন'),
    CachedLoanEvent(id: 'e2', type: 'repayment', amountPaisa: 500000, at: '2026-12-24T10:27:00.000Z', writer: 'লিটন'),
  ],
);

const _closedLoan = CachedLoan(
  id: 'L2',
  personId: 'p2',
  personName: 'রহিম',
  direction: 'borrow',
  principalPaisa: 20000,
  remainingPaisa: 0,
  pocketId: 'CASH',
  openedAt: '2026-12-20T04:00:00.000Z',
  status: 'closed',
  writer: 'মালিক',
);

Future<Harness> _open(WidgetTester t,
    {String role = 'admin', bool online = true, List<CachedPerson>? people, List<CachedLoan>? loans}) async {
  final h = await pumpApp(t,
      location: '/people',
      role: role,
      online: online,
      cache: sampleCache(
          pockets: {'CASH': 100000}, people: people ?? const [_karim, _rahim], loans: loans ?? const [_openLoan]));
  await settle(t);
  await tapOn(t, find.text('খাতা দেখি'));
  return h;
}

final _search = find.byKey(const Key('khata-search'));
final _filter = find.byKey(const Key('khata-filter'));

void main() {
  testWidgets('empty and no-match texts', (t) async {
    await _open(t, people: const [], loans: const []);
    expect(find.text('এখনো কেউ নেই। নতুন লিখি খুলে নতুন নাম যোগ করুন।'), findsOneWidget);
  });

  testWidgets('no match says কিছু মেলেনি।', (t) async {
    await _open(t);
    await tapOn(t, find.text('খুঁজুন'));
    await typeInto(t, _search, 'zzz');
    expect(find.text('কিছু মেলেনি।'), findsOneWidget);
    expect(find.text('করিম'), findsNothing);
  });

  testWidgets('card shows phone or ফোন নেই and the brief', (t) async {
    await _open(t, loans: const [_openLoan, _closedLoan]);
    expect(find.text('করিম'), findsOneWidget);
    expect(find.text('01711111111 · দিয়েছি বাকি ৳ ৫,০০০'), findsOneWidget);
    expect(find.text('ফোন নেই · শোধ হয়ে গেছে'), findsOneWidget);
  });

  testWidgets('search toggle clears query', (t) async {
    await _open(t);
    expect(_search, findsNothing);
    await tapOn(t, find.text('খুঁজুন'));
    expect(find.widgetWithText(TextField, 'নাম, ফোন, টাকা'), findsOneWidget);
    await typeInto(t, _search, 'রহিম');
    expect(find.text('করিম'), findsNothing);
    await tapOn(t, find.text('খুঁজুন'));
    expect(_search, findsNothing);
    expect(find.text('করিম'), findsOneWidget);
    await tapOn(t, find.text('খুঁজুন'));
    expect(t.widget<TextField>(_search).controller!.text, '');
  });

  testWidgets('filter sheet: chips, dates, দেখুন, সব মুছুন only when on, button highlighted', (t) async {
    final handle = t.ensureSemantics();
    await _open(t, loans: const [_openLoan, _closedLoan]);
    expect(t.getSemantics(_filter), isNot(isSemantics(isSelected: true)));
    await tapOn(t, find.text('ফিল্টার'));
    await t.pumpAndSettle();
    for (final label in ['সময়', 'সব', 'আজ', '৭ দিন', '৩০ দিন', 'শুরু', 'শেষ', 'ধরন', 'আমি দিয়েছি', 'আমি নিয়েছি', 'অবস্থা', 'এখনো খোলা', 'কিছু ফিরেছে', 'শোধ হয়ে গেছে', 'দেখুন']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('সব মুছুন'), findsNothing);
    await tapOn(t, find.text('আমি নিয়েছি'));
    expect(find.text('সব মুছুন'), findsOneWidget);
    await tapOn(t, find.text('দেখুন'));
    await t.pumpAndSettle();
    expect(find.text('রহিম'), findsOneWidget);
    expect(find.text('করিম'), findsNothing);
    expect(t.getSemantics(_filter), isSemantics(isSelected: true));
    await tapOn(t, find.text('ফিল্টার'));
    await t.pumpAndSettle();
    await tapOn(t, find.text('সব মুছুন'));
    expect(find.text('সব মুছুন'), findsNothing);
    // a date span: শেষ = 2026-12-21 keeps only the loan opened on the 20th
    await tapOn(t, find.byKey(const Key('filter-to')));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.edit_outlined));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '12/21/2026');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.text('12/21/2026'), findsOneWidget);
    await tapOn(t, find.text('দেখুন'));
    await t.pumpAndSettle();
    expect(find.text('রহিম'), findsOneWidget);
    expect(find.text('করিম'), findsNothing);
    handle.dispose();
  });

  testWidgets('opening a person sets the title, keeps the khata subtitle, back closes', (t) async {
    await _open(t);
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    expect(find.text('করিম'), findsNWidgets(2)); // header title and the detail heading
    expect(find.text('কার কাছে কত ধার'), findsOneWidget);
    expect(find.text('খাতা দেখি'), findsNothing);
    expect(find.text('খুঁজুন'), findsNothing);
    await tapOn(t, headerBack);
    await t.pumpAndSettle();
    expect(find.text('খাতা'), findsNWidgets(2)); // header title back to খাতা, plus the nav label
    expect(find.text('করিম'), findsOneWidget); // only the list card
    expect(find.text('খাতা দেখি'), findsOneWidget);
    expect(headerBack, findsNothing);
  });

  testWidgets('detail facts and history labels', (t) async {
    await _open(t);
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    expect(find.text('01711111111'), findsOneWidget);
    expect(find.text('খাতায় যোগ করেছেন লিটন'), findsOneWidget);
    for (final text in [
      'আমি দিয়েছি', 'কিছু ফিরেছে', 'এখন বাকি', '৳ ৫,০০০', 'মোট ছিল', 'পকেট', 'বিকাশ', 'কবে খোলা',
      'কবে ফেরত আশা', '২৫ ডিসে, ৬:০০ PM', 'কে লিখেছে', 'যা হয়েছে', 'শুরুতে দিয়েছি',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('২৪ ডিসে, ৪:২৭ PM'), findsOneWidget);
    expect(find.text('২৪ ডিসে, ৪:২৭ PM · লিটন'), findsNWidgets(2));
    expect(find.text('ফেরত পেয়েছি'), findsNWidgets(2)); // history line and the repay button
    await tapOn(t, headerBack);
    await t.pumpAndSettle();
    await tapOn(t, find.text('রহিম'));
    await t.pumpAndSettle();
    expect(find.text('ফোন নেই'), findsOneWidget);
    expect(find.text('খাতায় যোগ করেছেন কে লিখেছে জানা নেই'), findsOneWidget);
    expect(find.text('এই নামে এখনো ধার নেই।'), findsOneWidget);
  });

  testWidgets('repay only for owner on open synced loans', (t) async {
    final h = await _open(t, loans: const [_openLoan, _closedLoan]);
    final local = LocalStore(h.db);
    await t.runAsync(() => local.queueLoan(personId: 'p1', direction: 'borrow', principalPaisa: 3000, pocketId: 'CASH'));
    routerOf(t).go('/');
    await settle(t);
    routerOf(t).go('/people');
    await settle(t);
    await tapOn(t, find.text('খাতা দেখি'));
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    expect(find.text('ফোনে আছে, পরে যাবে'), findsOneWidget);
    expect(find.text('কত টাকা ফিরে এল'), findsOneWidget); // only the synced, open L1
    await tapOn(t, headerBack);
    await t.pumpAndSettle();
    await tapOn(t, find.text('রহিম'));
    await t.pumpAndSettle();
    expect(find.text('কত টাকা ফিরে এল'), findsNothing); // closed
  });

  testWidgets('staff see no repay row', (t) async {
    await _open(t, role: 'employee');
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    expect(find.text('যা হয়েছে'), findsOneWidget);
    expect(find.text('কত টাকা ফিরে এল'), findsNothing);
  });

  testWidgets('repay writes REPAY_IN into the loan pocket and shows popup', (t) async {
    final h = await _open(t);
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    final field = find.byKey(const Key('repay-L1'));
    await typeInto(t, field, '0');
    await tapOn(t, find.widgetWithText(OutlinedButton, 'ফেরত পেয়েছি'));
    await settle(t);
    expect((await t.runAsync(() => h.db.select(h.db.loanEvents).get()))!, isEmpty);
    await typeInto(t, field, '১০০');
    await tapOn(t, find.widgetWithText(OutlinedButton, 'ফেরত পেয়েছি'));
    await settle(t);
    final event = (await t.runAsync(() => h.db.select(h.db.loanEvents).get()))!.single;
    expect((event.loanId, event.type, event.amountPaisa), ('L1', 'repayment', 10000));
    final txn = (await t.runAsync(() => h.db.select(h.db.transactions).get()))!.single;
    expect(txn.txnType, 'REPAY_IN');
    final leg = (await t.runAsync(() => h.db.select(h.db.txnLegs).get()))!.single;
    expect((leg.pocketId, leg.amountPaisa), ('BKASH', 10000));
    expect(find.text('ফেরত সেভ হয়েছে'), findsOneWidget);
    expect(find.text('ফেরত পেয়েছি · ৳ ১০০'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2600)); // the saved toast closes itself
    await t.pumpAndSettle();
    expect(t.widget<TextField>(field).controller!.text, '');
  });

  testWidgets('a bad repay amount says ফেরত সেভ হয়নি', (t) async {
    await _open(t);
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    await typeInto(t, find.byKey(const Key('repay-L1')), '1.234');
    await tapOn(t, find.widgetWithText(OutlinedButton, 'ফেরত পেয়েছি'));
    await settle(t);
    expect(find.text('ফেরত সেভ হয়নি'), findsOneWidget);
  });

  testWidgets('double tap saves once', (t) async {
    final h = await _open(t);
    await tapOn(t, find.text('করিম'));
    await t.pumpAndSettle();
    await typeInto(t, find.byKey(const Key('repay-L1')), '100');
    final button = find.widgetWithText(OutlinedButton, 'ফেরত পেয়েছি');
    await t.ensureVisible(button);
    await t.pump();
    h.http.delay = const Duration(milliseconds: 30);
    await t.tap(button);
    await t.tap(button, warnIfMissed: false);
    await settle(t);
    h.http.delay = Duration.zero;
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 50));
      await settle(t);
    }
    expect((await t.runAsync(() => h.db.select(h.db.loanEvents).get()))!, hasLength(1));
  });

  testWidgets('offline shows cached and pending rows', (t) async {
    final h = await _open(t, online: false);
    final local = LocalStore(h.db);
    await t.runAsync(() => local.queuePerson('সুমন', ''));
    routerOf(t).go('/');
    await settle(t);
    routerOf(t).go('/people');
    await settle(t);
    await tapOn(t, find.text('খাতা দেখি'));
    expect(find.text('করিম'), findsOneWidget);
    expect(find.text('সুমন'), findsOneWidget);
    expect(find.text('ফোন নেই · এখনো ধার নেই'), findsNWidgets(2));
    expect(h.http.calls('GET /api/people'), 0);
  });

  testWidgets('no overflow at 320 wide', (t) async {
    await pumpApp(t,
        location: '/people',
        size: const Size(320, 640),
        cache: sampleCache(people: [
          const CachedPerson(id: 'p1', name: 'মোহাম্মদ আব্দুল করিম চৌধুরী', phone: '01711111111', writer: 'লিটন'),
        ], loans: [
          const CachedLoan(
            id: 'L1', personId: 'p1', personName: 'x', direction: 'lend', principalPaisa: 999999999900,
            remainingPaisa: 999999999900, pocketId: 'ROCKET', openedAt: '2026-12-24T10:27:00.000Z', status: 'open',
            writer: 'মোহাম্মদ আব্দুল করিম চৌধুরী',
          ),
        ]));
    await settle(t);
    await tapOn(t, find.text('খাতা দেখি'));
    await tapOn(t, find.text('মোহাম্মদ আব্দুল করিম চৌধুরী'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
