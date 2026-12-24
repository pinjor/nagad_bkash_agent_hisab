import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/ledger/ledger_view.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/features/khata/khata_data.dart';
import 'package:hisab360/features/khata/khata_logic.dart';

LoanView loan(
  String id, {
  String person = 'p1',
  String direction = 'lend',
  int principal = 50000,
  int? remaining,
  String status = 'open',
  String openedAt = '2026-12-20T04:00:00.000Z',
  String? dueAt,
  String? writer = 'মালিক',
  List<CachedLoanEvent> events = const [],
  bool pending = false,
}) =>
    LoanView(
      id: id,
      personId: person,
      personName: '',
      direction: direction,
      principalPaisa: principal,
      remainingPaisa: remaining ?? principal,
      pocketId: 'CASH',
      openedAt: openedAt,
      dueAt: dueAt,
      status: status,
      writer: writer,
      events: events,
      pending: pending,
    );

KhataGroup group(String id, String name, List<LoanView> loans, {String phone = ''}) =>
    KhataGroup(id: id, name: name, phone: phone, writer: 'মালিক', loans: loans);

List<String> loanIds(List<KhataGroup> groups) => [for (final g in groups) ...g.loans.map((l) => l.id)];

void main() {
  test('wrote falls back', () {
    expect(wrote(null), 'কে লিখেছে জানা নেই');
    expect(wrote('  '), 'কে লিখেছে জানা নেই');
    expect(wrote(' রহিম '), 'রহিম');
  });

  test('status texts', () {
    expect(loanStatusText(loan('a', status: 'closed', pending: true)), 'ফোনে আছে, পরে যাবে');
    expect(loanStatusText(loan('a', status: 'closed')), 'শোধ হয়ে গেছে');
    expect(loanStatusText(loan('a', status: 'partial')), 'কিছু ফিরেছে');
    expect(loanStatusText(loan('a')), 'এখনো খোলা');
  });

  test('brief: none, both sides, all repaid', () {
    expect(khataBrief(group('p1', 'করিম', []), Digits.bn), 'এখনো ধার নেই');
    final both = group('p1', 'করিম', [
      loan('a', principal: 50000),
      loan('b', direction: 'borrow', principal: 20000),
      loan('c', principal: 10000),
    ]);
    expect(khataBrief(both, Digits.bn), 'দিয়েছি বাকি ৳ ৬০০ · নিয়েছি বাকি ৳ ২০০');
    expect(khataBrief(group('p1', 'করিম', [loan('a', direction: 'borrow', principal: 20000)]), Digits.en),
        'নিয়েছি বাকি ৳ 200');
    expect(khataBrief(group('p1', 'করিম', [loan('a', remaining: 0, status: 'closed')]), Digits.bn), 'শোধ হয়ে গেছে');
  });

  test('loan pockets for lend and borrow', () {
    expect(loanPockets('lend').map((p) => p.id), ['CASH', 'BKASH', 'NAGAD', 'ROCKET', 'FLEXI']);
    expect(loanPockets('borrow').map((p) => p.id), ['CASH', 'BKASH', 'NAGAD', 'ROCKET']);
  });

  test('way and state filters', () {
    final groups = [
      group('p1', 'করিম', [
        loan('lend-open'),
        loan('borrow-partial', direction: 'borrow', status: 'partial'),
        loan('lend-closed', remaining: 0, status: 'closed'),
      ]),
    ];
    expect(loanIds(listKhata(groups, const KhataFilter(way: 'borrow'), Digits.bn)), ['borrow-partial']);
    expect(loanIds(listKhata(groups, const KhataFilter(state: 'open'), Digits.bn)), ['lend-open']);
    expect(loanIds(listKhata(groups, const KhataFilter(state: 'closed'), Digits.bn)), ['lend-closed']);
    expect(loanIds(listKhata(groups, const KhataFilter(way: 'lend', state: 'partial'), Digits.bn)), isEmpty);
  });

  test('date span overrides window', () {
    final now = DateTime.parse('2026-12-24T06:00:00Z');
    final groups = [
      group('p1', 'করিম', [
        loan('old', openedAt: '2026-12-01T04:00:00.000Z'),
        loan('today', openedAt: '2026-12-24T03:00:00.000Z'),
      ]),
    ];
    expect(loanIds(listKhata(groups, const KhataFilter(when: 'today'), Digits.bn, now: now)), ['today']);
    expect(loanIds(listKhata(groups, const KhataFilter(when: '7'), Digits.bn, now: now)), ['today']);
    expect(
      loanIds(listKhata(groups, const KhataFilter(when: 'today', from: '2026-12-01', to: '2026-12-01'), Digits.bn,
          now: now)),
      ['old'],
    );
    expect(loanIds(listKhata(groups, const KhataFilter(to: '2026-12-10'), Digits.bn, now: now)), ['old']);
    expect(const KhataFilter(to: '2026-12-10').on, isTrue);
    expect(const KhataFilter().on, isFalse);
  });

  test('query on person keeps all loans', () {
    final groups = [
      group('p1', 'করিম', [loan('a'), loan('b', principal: 70000)], phone: '01711111111'),
      group('p2', 'রহিম', [loan('c', person: 'p2')]),
    ];
    expect(loanIds(listKhata(groups, const KhataFilter(query: 'করিম'), Digits.bn)), ['a', 'b']);
    expect(loanIds(listKhata(groups, const KhataFilter(query: '০১৭১১'), Digits.bn)), ['a', 'b']);
  });

  test('query on loan amount keeps only that loan', () {
    final groups = [
      group('p1', 'করিম', [loan('a'), loan('b', principal: 70000)]),
    ];
    expect(loanIds(listKhata(groups, const KhataFilter(query: '৭০০'), Digits.bn)), ['b']);
    expect(loanIds(listKhata(groups, const KhataFilter(query: 'ফেরতের দিন ঠিক নেই'), Digits.bn)), ['a', 'b']);
    final withEvent = [
      group('p1', 'করিম', [
        loan('a', events: const [
          CachedLoanEvent(id: 'e', type: 'repayment', amountPaisa: 12300, at: '2026-12-21T04:00:00.000Z', writer: 'রহিম'),
        ]),
        loan('b'),
      ]),
    ];
    expect(loanIds(listKhata(withEvent, const KhataFilter(query: '১২৩'), Digits.bn)), ['a']);
  });

  test('filter on drops empty groups; off keeps matching people without loans', () {
    final groups = [
      group('p1', 'করিম', [loan('a', direction: 'borrow')]),
      group('p2', 'রহিম', []),
    ];
    expect(listKhata(groups, const KhataFilter(), Digits.bn).map((g) => g.id), ['p1', 'p2']);
    expect(listKhata(groups, const KhataFilter(query: 'রহিম'), Digits.bn).map((g) => g.id), ['p2']);
    expect(listKhata(groups, const KhataFilter(way: 'lend'), Digits.bn), isEmpty);
    expect(listKhata(groups, const KhataFilter(way: 'borrow'), Digits.bn).map((g) => g.id), ['p1']);
  });

  test('groups put people first and add loan-only people by loan name', () {
    const data = KhataData(
      people: [KhataPerson(id: 'p1', name: 'করিম', phone: '01711111111', writer: 'মালিক')],
      loans: [],
    );
    final withLoans = KhataData(people: data.people, loans: [
      loan('a'),
      const LoanView(
        id: 'b',
        personId: 'p9',
        personName: 'অচেনা',
        direction: 'lend',
        principalPaisa: 100,
        remainingPaisa: 100,
        pocketId: 'CASH',
        openedAt: '2026-12-20T04:00:00.000Z',
        status: 'open',
      ),
    ]);
    final groups = khataGroups(withLoans);
    expect(groups.map((g) => (g.id, g.name, g.loans.length)), [('p1', 'করিম', 1), ('p9', 'অচেনা', 1)]);
    expect(groups.first.phone, '01711111111');
  });
}
