import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/db/database.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/ledger/ledger_view.dart';

import '../support/fixture.dart';

Map<String, dynamic> viewJson(LedgerView v) => {
      'totals': v.totals,
      'today': v.today.toJson(),
      'lendOpen': v.lendOpen,
      'borrowOpen': v.borrowOpen,
      'lendCount': v.lendCount,
      'borrowCount': v.borrowCount,
      'configured': v.configured,
    };

/// Same projection as src/test/parity-fixture.test.ts `projectLoan`.
Map<String, dynamic> loanJson(LoanView l) => {
      'id': l.id,
      'person_id': l.personId,
      'person_name': l.personName,
      'direction': l.direction,
      'principal_paisa': l.principalPaisa,
      'remaining_paisa': l.remainingPaisa,
      'pocket_id': l.pocketId,
      'opened_at': l.openedAt,
      'due_at': l.dueAt,
      'closed_at': l.closedAt,
      'status': l.status,
      'writer': l.writer,
      'pending': l.pending,
      'events': [
        for (final e in l.events) {'id': e.id, 'type': e.type, 'amount_paisa': e.amountPaisa, 'at': e.at, 'writer': e.writer},
      ],
    };

void main() {
  group('loansWithPending (fixture)', () {
    for (final c in fixtureCases('loansWithPending')) {
      test(c['name'] as String, () {
        List<Map<String, dynamic>> maps(Object? v) => (v as List).cast<Map<String, dynamic>>();
        final loans = loansWithPending(
          maps(c['cached']).map(CachedLoan.fromJson).toList(),
          maps(c['localLoans']).map(loanFromFixture).toList(),
          maps(c['events']).map(eventFromFixture).toList(),
          (c['names'] as Map).cast<String, String>(),
        );
        expect(loans.map(loanJson).toList(), c['out']);
      });
    }
  });

  final today = '${loadFixture()['now']}'.substring(0, 10); // 06:00Z → same day in Dhaka

  group('mergeLedger (fixture)', () {
    for (final c in fixtureCases('mergeLedger')) {
      test(c['name'] as String, () {
        final view = mergeLedger(
          cacheFromFixture(c['base']),
          snapshotFromFixture((c['local'] as Map).cast<String, dynamic>()),
          today: today,
        );
        expect(viewJson(view), c['out']);
      });
    }
  });

  group('dharPaisa (fixture)', () {
    for (final c in fixtureCases('dharPaisa')) {
      test('${c['items']}', () {
        final items = [
          for (final i in (c['items'] as List).cast<Map<String, dynamic>>())
            (txnType: i['txn_type'] as String, amountPaisa: i['amount_paisa'] as int),
        ];
        final d = dharPaisa(items);
        expect({'given': d.given, 'taken': d.taken, 'backIn': d.backIn, 'backOut': d.backOut}, c['out']);
      });
    }
  });

  // Port of src/features/foundations/ledger-view.test.ts
  const cache = LedgerCache(
    pockets: {'CASH': 55000, 'BKASH': 10000},
    today: TodayTotals(salePaisa: 50000, cashOutPaisa: 10000, txnCount: 7),
    lendOpen: 10000,
    borrowOpen: 5000,
    lendCount: 1,
    borrowCount: 1,
    configured: true,
    loans: [
      CachedLoan(
        id: 'loan-1',
        personId: 'p1',
        personName: 'করিম',
        direction: 'lend',
        principalPaisa: 20000,
        remainingPaisa: 10000,
        pocketId: 'CASH',
        openedAt: '2026-11-17T10:00:00.000Z',
        status: 'partial',
      ),
    ],
  );

  TxnRow txn(String id, String type, int amount) =>
      txnFromFixture({'id': id, 'status': 'active', 'txn_type': type, 'amount_paisa': amount, 'date': today});

  test('keeps the last server balances and adds the phone-only entry', () {
    final view = mergeLedger(
      cache,
      LocalSnapshot(
        pocketIds: const ['CASH', 'BKASH'],
        transactions: [txn('new', 'CASH_IN', 2500), txn('lend', 'LEND', 4000), txn('borrow', 'BORROW', 1500)],
        legs: const [LegRow(id: 'g1', txnId: 'new', pocketId: 'CASH', amountPaisa: 2500)],
        loans: const [],
        events: const [
          LoanEventRow(id: 'pay', loanId: 'loan-1', type: 'repayment', amountPaisa: 1000, at: 1, synced: false, writer: ''),
        ],
        people: const [],
      ),
      today: today,
    );
    expect(view.totals['CASH'], 57500);
    expect(view.totals['BKASH'], 10000);
    expect(view.today.salePaisa, 52500);
    expect(view.today.lendPaisa, 4000);
    expect(view.today.borrowPaisa, 1500);
    expect(view.today.txnCount, 10);
    expect(view.lendOpen, 9000);
    expect(view.configured, isTrue);
  });

  test('loansWithPending lowers a cached loan and adds a local one', () {
    final loans = loansWithPending(
      cache.loans,
      [loanFromFixture({'id': 'L2', 'person_id': 'p2', 'direction': 'borrow', 'principal_paisa': 3000, 'pocket_id': 'CASH', 'opened_at': 0})],
      [
        eventFromFixture({'id': 'x1', 'loan_id': 'loan-1', 'type': 'repayment', 'amount_paisa': 10000, 'at': 0}),
        eventFromFixture({'id': 'x2', 'loan_id': 'L2', 'type': 'open', 'amount_paisa': 3000, 'at': 0}),
      ],
      {'p2': 'রহিম'},
    );
    expect(loans.length, 2);
    expect(loans[0].remainingPaisa, 0);
    expect(loans[0].status, 'closed');
    expect(loans[0].events.single.at, '1970-01-01T00:00:00.000Z');
    expect(loans[0].pending, isFalse);
    expect(loans[1].personName, 'রহিম');
    expect(loans[1].remainingPaisa, 3000);
    expect(loans[1].openedAt, '1970-01-01T00:00:00.000Z');
    expect(loans[1].dueAt, isNull);
    expect(loans[1].pending, isTrue);
  });
}
