import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/features/reports/report_logic.dart';

import '../support/fixture.dart';

ReportLine line(String id, String type, int paisa,
        {String pocket = 'CASH', String phone = '', String party = '', String actor = '', bool pending = false}) =>
    ReportLine(
      id: id,
      txnType: type,
      amountPaisa: paisa,
      createdAt: '2026-12-24T04:30:00.000Z',
      actor: actor,
      pocketId: pocket,
      phone: phone,
      party: party,
      pending: pending,
    );

PendingLine pend(String date, ReportLine l) => PendingLine(date: date, line: l);

const today = '2026-12-24';

void main() {
  test('pending lines skip OPENING and voided, take the negative leg pocket', () {
    final snap = snapshotFromFixture({
      'transactions': [
        {'id': 't1', 'txn_type': 'CASH_OUT', 'amount_paisa': 5000, 'date': '2026-12-24', 'created_at': 1798086600000, 'writer': 'রহিম', 'phone': '01711111111'},
        {'id': 't2', 'txn_type': 'OPENING', 'amount_paisa': 9000, 'date': '2026-12-24'},
        {'id': 't3', 'txn_type': 'CASH_IN', 'amount_paisa': 7000, 'date': '2026-12-23', 'status': 'voided'},
        {'id': 't4', 'txn_type': 'FLEXI', 'amount_paisa': 2000, 'date': '2026-12-22', 'party': 'করিম'},
      ],
      'legs': [
        {'txn_id': 't1', 'pocket_id': 'BKASH', 'amount_paisa': 5000},
        {'txn_id': 't1', 'pocket_id': 'CASH', 'amount_paisa': -5000},
        {'txn_id': 't4', 'pocket_id': 'FLEXI', 'amount_paisa': 2000},
      ],
    });
    final rows = pendingReportLines(snap);
    expect(rows.map((r) => r.line.id), ['t1', 't4']);
    final first = rows.first;
    expect(first.date, '2026-12-24');
    expect(first.line.pocketId, 'CASH');
    expect(first.line.createdAt, DateTime.fromMillisecondsSinceEpoch(1798086600000, isUtc: true).toIso8601String());
    expect(first.line.createdAt.endsWith('Z'), isTrue);
    expect(first.line.actor, 'রহিম');
    expect(first.line.phone, '01711111111');
    expect(first.line.pending, isTrue);
    expect(rows[1].line.pocketId, 'FLEXI');
    expect(rows[1].line.party, 'করিম');
  });

  test('range precedence and windows', () {
    expect(const ReportFilter().range, 'today', reason: 'রিপোর্ট opens on আজ (ADR-0015)');
    expect(const ReportFilter().on, isFalse);
    expect(const ReportFilter(range: '7').on, isTrue);
    bool hit(String d, ReportFilter f) => inReportRange(d, f, today: today);
    expect(hit('2026-12-24', const ReportFilter(range: 'today')), isTrue);
    expect(hit('2026-12-23', const ReportFilter(range: 'today')), isFalse);
    expect(hit('2026-12-18', const ReportFilter(range: '7')), isTrue);
    expect(hit('2026-12-17', const ReportFilter(range: '7')), isFalse);
    expect(hit('2026-11-25', const ReportFilter(range: '30')), isTrue);
    expect(hit('2026-11-24', const ReportFilter(range: '30')), isFalse);
    expect(hit('2026-12-25', const ReportFilter(range: '7')), isFalse);
    expect(hit('2020-01-01', const ReportFilter(range: 'all')), isTrue);
    expect(hit('2020-01-01', const ReportFilter(range: 'custom')), isTrue);
    // dates win over the chip, and either side may be empty
    expect(hit('2020-01-01', const ReportFilter(range: 'today', from: '2019-12-31')), isTrue);
    expect(hit('2026-12-24', const ReportFilter(range: 'today', to: '2026-12-01')), isFalse);
    expect(hit('2026-12-10', const ReportFilter(from: '2026-12-10', to: '2026-12-10')), isTrue);
    expect(hit('2026-12-11', const ReportFilter(from: '2026-12-10', to: '2026-12-10')), isFalse);
  });

  test('REPAY kind matches both repay types', () {
    expect(matchesKind('REPAY_IN', 'REPAY'), isTrue);
    expect(matchesKind('REPAY_OUT', 'REPAY'), isTrue);
    expect(matchesKind('LEND', 'REPAY'), isFalse);
    expect(matchesKind('LEND', ''), isTrue);
    expect(matchesKind('CASH_IN', 'CASH_OUT'), isFalse);
  });

  test('filter on ignores the query', () {
    expect(const ReportFilter(query: 'x').on, isFalse);
    expect(const ReportFilter(range: 'today').on, isFalse, reason: 'আজ is the default (ADR-0015)');
    expect(const ReportFilter(range: '7').on, isTrue);
    expect(const ReportFilter(pocket: 'BKASH').on, isTrue);
    expect(const ReportFilter(to: '2026-12-01').on, isTrue);
  });

  test('merge puts pending first, drops duplicate ids, adds pending-only days, newest first', () {
    final server = [
      ReportDay(date: '2026-12-22', lines: [line('s1', 'CASH_IN', 100), line('p1', 'CASH_IN', 100)]),
      ReportDay(date: '2026-12-10', lines: [line('old', 'CASH_IN', 100)]),
      ReportDay(date: '2026-12-23', lines: [line('s2', 'CASH_OUT', 100)]),
    ];
    final pending = [
      pend('2026-12-22', line('p1', 'CASH_IN', 100, pending: true)),
      pend('2026-12-24', line('p2', 'LEND', 100, pending: true)),
      pend('2026-12-24', line('p3', 'BORROW', 100, pocket: 'BKASH', pending: true)),
      pend('2026-12-01', line('p4', 'CASH_IN', 100, pending: true)),
    ];
    final days = mergeReportDays(server, pending, const ReportFilter(range: '7'), today: today);
    expect(days.map((d) => d.date), ['2026-12-24', '2026-12-23', '2026-12-22']);
    expect(days[0].lines.map((l) => l.id), ['p2', 'p3']);
    expect(days[2].lines.map((l) => l.id), ['p1', 's1']);
    expect(days[2].lines.first.pending, isTrue);

    final cash = mergeReportDays(server, pending, const ReportFilter(pocket: 'CASH'), today: today);
    expect(cash.first.lines.map((l) => l.id), ['p2']);
    final kind = mergeReportDays(server, pending, const ReportFilter(kind: 'BORROW'), today: today);
    expect(kind.first.lines.map((l) => l.id), ['p3']);
  });

  test('13 stats in order with dhar net of repayments', () {
    final rows = reportStats([
      line('a', 'LEND', 100000),
      line('b', 'REPAY_IN', 40000),
      line('c', 'BORROW', 50000),
      line('d', 'REPAY_OUT', 20000),
    ], Digits.en);
    expect(rows.map((r) => r.key), [
      'CASH_IN', 'CASH_OUT', 'pocket:CASH', 'pocket:BKASH', 'pocket:NAGAD', 'pocket:ROCKET',
      'FLEXI', 'pocket:PHARMA', 'LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT', 'pocket:MOBILE',
    ]);
    expect(rows.map((r) => r.label), [
      'ঢুকেছে', 'বের হয়েছে', 'হাতে নগদ', 'বিকাশ', 'নগদ', 'রকেট',
      'ফ্লেক্সিলোড', 'ফার্মেসি', 'ধার দিয়েছি', 'ধার নিয়েছি', 'ফেরত পেয়েছি', 'ফেরত দিয়েছি', 'মোবাইল',
    ]);
    String amount(String key) => rows.firstWhere((r) => r.key == key).amount;
    expect(amount('LEND'), taka(60000, Digits.en));
    expect(amount('REPAY_IN'), taka(40000, Digits.en));
    expect(amount('BORROW'), taka(30000, Digits.en));
    expect(amount('REPAY_OUT'), taka(20000, Digits.en));
    expect(amount('pocket:CASH'), taka(210000, Digits.en));
    expect(rows.first.tone, 'in');
    expect(rows.first.money, MoneyTone.gave);
    expect(rows[1].money, MoneyTone.took);
    expect(rows[2].money, MoneyTone.none);
    expect(rows[10].tone, 'repay-in');
  });

  test('flexi stat stays ৳ ০ for flexi pocket cash-ins (KI-03)', () {
    final rows = reportStats([line('f', 'CASH_IN', 5000, pocket: 'FLEXI')], Digits.bn);
    expect(rows.firstWhere((r) => r.key == 'FLEXI').amount, '৳ ০');
    expect(rows.firstWhere((r) => r.key == 'CASH_IN').amount, '৳ ৫০');
  });

  test('split stats', () {
    final s = splitStats(const [], Digits.bn);
    expect(s.rest.map((r) => r.key), [
      'CASH_IN', 'CASH_OUT', 'pocket:CASH', 'pocket:BKASH', 'pocket:NAGAD', 'pocket:ROCKET', 'FLEXI', 'pocket:PHARMA',
    ]);
    expect(s.loans.map((r) => r.key), ['LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT']);
    expect(s.mobile.key, 'pocket:MOBILE');
  });

  test('line titles and chip tones', () {
    expect(lineTitle(line('a', 'LEND', 1, party: ' করিম ')), 'করিম');
    expect(lineTitle(line('a', 'REPAY_OUT', 1)), 'নাম নেই');
    expect(lineTitle(line('a', 'CASH_IN', 1, pocket: 'PHARMA', phone: '01711111111')), 'নাম নেই');
    expect(lineTitle(line('a', 'CASH_OUT', 1, pocket: 'MOBILE', party: 'দোকান')), 'দোকান');
    expect(lineTitle(line('a', 'CASH_IN', 1, phone: '01711111111')), '01711111111');
    expect(lineTitle(line('a', 'CASH_OUT', 1, pocket: 'BKASH')), 'ফোন নেই');
    expect(chipTone('LEND'), 'lend');
    expect(chipTone('BORROW'), 'borrow');
    expect(chipTone('REPAY_IN'), 'repay-in');
    expect(chipTone('CASH_IN'), 'repay-in');
    expect(chipTone('FLEXI'), 'flexi');
    expect(chipTone('CASH_OUT'), 'repay-out');
    expect(chipTone('REPAY_OUT'), 'repay-out');
    expect(kindLabel['REPAY_IN'], 'ফেরত পেয়েছি');
    expect(kindLabel.length, 7);
  });

  test('search by day title keeps whole day; by amount keeps matching lines', () {
    final days = [
      ReportDay(date: '2026-12-24', lines: [line('a', 'CASH_IN', 5000), line('b', 'CASH_OUT', 12000, actor: 'রহিম')]),
      ReportDay(date: '2026-12-23', lines: [line('c', 'LEND', 7000, party: 'করিম', pending: true)]),
    ];
    final byTitle = searchDays(days, 'ডিসেম্বর, ২০২৬', Digits.bn);
    expect(byTitle.map((d) => d.lines.length), [2, 1]);
    final byDay = searchDays(days, '২৪ ডিসেম্বর', Digits.bn);
    expect(byDay.map((d) => d.date), ['2026-12-24']);
    expect(byDay.single.lines.length, 2);
    final byAmount = searchDays(days, '120', Digits.bn);
    expect(byAmount.single.lines.map((l) => l.id), ['b']);
    expect(searchDays(days, 'রহিম', Digits.bn).single.lines.map((l) => l.id), ['b']);
    expect(searchDays(days, 'ফোনে আছে', Digits.bn).single.lines.map((l) => l.id), ['c']);
    expect(searchDays(days, 'zzz', Digits.bn), isEmpty);
    final keepsEmpty = searchDays([const ReportDay(date: '2026-12-20', lines: [])], '  ', Digits.bn);
    expect(keepsEmpty.length, 1);
  });

  test('day lines filter by stat and query', () {
    final day = ReportDay(date: '2026-12-24', lines: [
      line('a', 'CASH_IN', 5000, pocket: 'BKASH'),
      line('b', 'CASH_OUT', 12000),
    ]);
    expect(dayLines(day, '', '', Digits.bn).length, 2);
    expect(dayLines(day, 'pocket:BKASH', '', Digits.bn).map((l) => l.id), ['a']);
    expect(dayLines(day, 'CASH_OUT', '', Digits.bn).map((l) => l.id), ['b']);
    expect(dayLines(day, '', '120', Digits.bn).map((l) => l.id), ['b']);
  });

  test('range label for chips and custom dates', () {
    expect(rangeLabel(const ReportFilter()), 'আজ', reason: 'the default is আজ (ADR-0015)');
    expect(rangeLabel(const ReportFilter(range: '7')), '৭ দিন');
    expect(rangeLabel(const ReportFilter(range: 'today')), 'আজ');
    expect(rangeLabel(const ReportFilter(range: 'all')), 'সব');
    expect(rangeLabel(const ReportFilter(range: 'custom', from: '2026-12-01')), '2026-12-01 – …');
    expect(rangeLabel(const ReportFilter(range: 'custom', to: '2026-12-09')), '… – 2026-12-09');
    expect(rangeLabel(const ReportFilter(range: 'custom')), '');
    expect(kindText(''), 'সব ধরন');
    expect(kindText('REPAY'), 'ফেরত');
    expect(kindText('CASH_IN'), 'টাকা ঢুকেছে');
    expect(pocketText(''), 'সব পকেট');
    expect(pocketText('NAGAD'), 'নগদ');
    expect(pocketText('XYZ'), 'পকেট');
  });

  test('a বাতিল line never counts in totals or the count (ADR-0017)', () {
    final gone = line('v', 'CASH_OUT', 20000).copyWith(status: 'void');
    final rows = reportStats([line('a', 'CASH_IN', 50000), gone], Digits.bn);
    expect(rows.firstWhere((r) => r.key == 'CASH_OUT').amount, taka(0));
    expect(rows.firstWhere((r) => r.key == 'pocket:CASH').amount, taka(50000));
    expect(countedLines([line('a', 'CASH_IN', 50000), gone]), 1);
  });
}
