import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/features/khata/khata_logic.dart';
import 'package:hisab360/features/shell/app_shell.dart';

import '../support/screen_harness.dart';

// খাতা in English (ADR-0026).
const _karim = CachedPerson(id: 'p1', name: 'করিম', phone: '01711111111', writer: 'লিটন');
const _rahim = CachedPerson(id: 'p2', name: 'রহিম', phone: '', writer: '');
const _loan = CachedLoan(
  id: 'L1',
  personId: 'p1',
  personName: 'করিম',
  direction: 'lend',
  principalPaisa: 1000000,
  remainingPaisa: 500000,
  pocketId: 'BKASH',
  openedAt: '2026-12-24T10:27:00.000Z',
  status: 'partial',
  writer: 'লিটন',
  events: [CachedLoanEvent(id: 'e1', type: 'open', amountPaisa: 1000000, at: '2026-12-24T10:27:00.000Z', writer: 'লিটন')],
);

Future<void> _open(WidgetTester t, {List<CachedPerson> people = const [_karim, _rahim], List<CachedLoan> loans = const [_loan]}) async {
  await pumpApp(t, lang: 'en', location: '/people', cache: sampleCache(pockets: {'CASH': 100000}, people: people, loans: loans));
  await settle(t);
}

void main() {
  tearDown(() => currentLang = Lang.bn);

  testWidgets('the loan form is in English', (t) async {
    await _open(t);
    expect(find.text('View ledger'), findsOneWidget);
    await tapOn(t, find.text('New loan'));
    await t.pumpAndSettle();
    expect(find.text('Lent'), findsWidgets);
    expect(find.text('Borrowed'), findsWidgets);
    expect(find.text('With whom'), findsWidgets);
  });

  testWidgets('the ledger list is in English', (t) async {
    await _open(t);
    await tapOn(t, find.text('View ledger'));
    expect(find.text('01711111111 · Owed to you: ৳ 5,000'), findsOneWidget);
    expect(find.text('No phone · No loans yet'), findsOneWidget);
    expect(find.text('Search'), findsWidgets);
    expect(find.text('Filter'), findsWidgets);
  });

  testWidgets('an empty ledger says so in English', (t) async {
    await _open(t, people: const [], loans: const []);
    await tapOn(t, find.text('View ledger'));
    expect(find.text('No one yet. Open New loan to add a name.'), findsOneWidget);
  });

  test('loan words and problems are in English', () {
    currentLang = Lang.en;
    expect(wrote(''), 'Writer unknown');
    expect(loanWay('lend'), 'I lent');
    expect(loanWay('borrow'), 'I borrowed');
    expect(loanReviewProblem(amount: 'x', personId: 'p1', direction: 'lend', balance: 0), 'Enter a valid amount');
    expect(loanReviewProblem(amount: '10', personId: '', direction: 'lend', balance: 0), 'Choose a name first');
    expect(loanReviewProblem(amount: '', personId: 'p1', direction: 'lend', balance: 0), 'Enter the amount');
    expect(loanReviewProblem(amount: '10', personId: 'p1', direction: 'lend', balance: 0), "Can't be more than the usable balance");
    expect(loanSaveProblem(amount: '10', personId: '', direction: 'borrow', pocket: 'CASH', balance: 0), 'Choose a name first, then enter the amount');
    expect(loanSaveProblem(amount: '10', personId: 'p1', direction: 'borrow', pocket: 'FLEXI', balance: 0), "This pocket can't be used here");
    const group = KhataGroup(id: 'p', name: 'n', phone: '', writer: '', loans: []);
    expect(khataBrief(group, Digits.en), 'No loans yet');
  });

  testWidgets('English, then Bangla, shows today\'s Bangla', (t) async {
    await _open(t);
    expect(find.text('View ledger'), findsOneWidget);
    final container = ProviderScope.containerOf(t.element(find.byType(AppShell)));
    unawaited(container.read(hisabControllerProvider.notifier).setLang(Lang.bn));
    await settle(t);
    expect(find.text('খাতা দেখি'), findsOneWidget);
    expect(find.text('View ledger'), findsNothing);
  });
}
