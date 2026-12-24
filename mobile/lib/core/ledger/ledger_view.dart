// What the screens show: the server copy plus everything still on the phone.
// Ported line for line from src/features/foundations/ledger-view.ts, money.ts
// `balances` and Reports.tsx `dharPaisa`. Proven by the parity fixture.

import '../api/models.dart';
import '../db/database.dart';
import '../db/local_store.dart';
import '../money.dart';

class LedgerView {
  const LedgerView({
    required this.totals,
    required this.today,
    required this.lendOpen,
    required this.borrowOpen,
    required this.lendCount,
    required this.borrowCount,
    required this.configured,
  });

  static const empty = LedgerView(
    totals: {},
    today: TodayTotals(),
    lendOpen: 0,
    borrowOpen: 0,
    lendCount: 0,
    borrowCount: 0,
    configured: false,
  );

  final Map<String, int> totals;
  final TodayTotals today;
  final int lendOpen, borrowOpen, lendCount, borrowCount;
  final bool configured;

  /// Sum of all pockets (the "usable balance", BR-07).
  int get total => totals.values.fold(0, (a, b) => a + b);
}

/// Active local transactions dated [today] (default: Dhaka today).
TodayTotals localToday(List<TxnRow> txns, {String? today}) {
  final day = today ?? dhakaToday();
  var sale = 0, cashOut = 0, lend = 0, borrow = 0, count = 0;
  for (final t in txns) {
    if (t.status != 'active' || t.date != day) continue;
    count += 1;
    if (t.txnType == 'CASH_IN') sale += t.amountPaisa;
    if (t.txnType == 'CASH_OUT') cashOut += t.amountPaisa;
    if (t.txnType == 'LEND') lend += t.amountPaisa;
    if (t.txnType == 'BORROW') borrow += t.amountPaisa;
  }
  return TodayTotals(salePaisa: sale, cashOutPaisa: cashOut, lendPaisa: lend, borrowPaisa: borrow, txnCount: count);
}

/// Per-pocket sum of legs of active transactions (web money.ts `balances`).
Map<String, int> balances(List<String> pocketIds, List<TxnRow> txns, List<LegRow> legs) {
  final active = {for (final t in txns) if (t.status == 'active') t.id};
  final totals = {for (final id in pocketIds) id: 0};
  for (final leg in legs) {
    if (active.contains(leg.txnId)) totals[leg.pocketId] = (totals[leg.pocketId] ?? 0) + leg.amountPaisa;
  }
  return totals;
}

LedgerView mergeLedger(LedgerCache? base, LocalSnapshot local, {String? today}) {
  final totals = <String, int>{...?base?.pockets};
  for (final id in local.pocketIds) {
    totals.putIfAbsent(id, () => 0);
  }
  final pending = balances(local.pocketIds, local.transactions, local.legs);
  pending.forEach((id, amount) => totals[id] = (totals[id] ?? 0) + amount);

  final t = localToday(local.transactions, today: today);
  final b = base?.today ?? const TodayTotals();
  final day = TodayTotals(
    salePaisa: b.salePaisa + t.salePaisa,
    cashOutPaisa: b.cashOutPaisa + t.cashOutPaisa,
    lendPaisa: b.lendPaisa + t.lendPaisa,
    borrowPaisa: b.borrowPaisa + t.borrowPaisa,
    txnCount: b.txnCount + t.txnCount,
  );

  var lendOpen = base?.lendOpen ?? 0;
  var borrowOpen = base?.borrowOpen ?? 0;
  var lendCount = base?.lendCount ?? 0;
  var borrowCount = base?.borrowCount ?? 0;
  final localIds = {for (final l in local.loans) l.id};
  for (final loan in local.loans) {
    final repaid = local.events
        .where((e) => e.loanId == loan.id && e.type == 'repayment')
        .fold<int>(0, (sum, e) => sum + e.amountPaisa);
    final remaining = loan.principalPaisa - repaid;
    if (loan.direction == 'lend') {
      lendOpen += remaining;
      lendCount += 1;
    } else {
      borrowOpen += remaining;
      borrowCount += 1;
    }
  }
  for (final e in local.events) {
    if (e.type != 'repayment' || localIds.contains(e.loanId)) continue;
    final known = base?.loans.where((l) => l.id == e.loanId).firstOrNull;
    if (known == null) continue;
    if (known.direction == 'lend') {
      lendOpen -= e.amountPaisa;
    } else {
      borrowOpen -= e.amountPaisa;
    }
  }
  return LedgerView(
    totals: totals,
    today: day,
    lendOpen: lendOpen,
    borrowOpen: borrowOpen,
    lendCount: lendCount,
    borrowCount: borrowCount,
    configured: base?.configured ?? false,
  );
}

/// A loan as the খাতা screens show it: server copy or phone-only (`pending`).
class LoanView extends CachedLoan {
  const LoanView({
    required super.id,
    required super.personId,
    required super.personName,
    required super.direction,
    required super.principalPaisa,
    required super.remainingPaisa,
    required super.pocketId,
    required super.openedAt,
    super.dueAt,
    super.closedAt,
    required super.status,
    super.writer,
    super.events,
    this.pending = false,
  });
  final bool pending;
}

String _iso(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

CachedLoanEvent _event(LoanEventRow e) =>
    CachedLoanEvent(id: e.id, type: e.type, amountPaisa: e.amountPaisa, at: _iso(e.at), writer: e.writer);

List<LoanView> loansWithPending(
  List<CachedLoan>? cached,
  List<LoanRow> localLoans,
  List<LoanEventRow> events,
  Map<String, String> names,
) {
  final server = cached ?? const <CachedLoan>[];
  final known = {for (final l in server) l.id};
  final adjusted = server.map((loan) {
    final extra = events
        .where((e) => e.loanId == loan.id && e.type == 'repayment' && !loan.events.any((row) => row.id == e.id))
        .toList();
    final remaining = loan.remainingPaisa - extra.fold<int>(0, (sum, e) => sum + e.amountPaisa);
    return LoanView(
      id: loan.id,
      personId: loan.personId,
      personName: loan.personName,
      direction: loan.direction,
      principalPaisa: loan.principalPaisa,
      remainingPaisa: remaining,
      pocketId: loan.pocketId,
      openedAt: loan.openedAt,
      dueAt: loan.dueAt,
      closedAt: loan.closedAt,
      status: remaining <= 0 ? 'closed' : loan.status,
      writer: loan.writer,
      events: [...loan.events, ...extra.map(_event)],
    );
  });
  final pending = localLoans.where((l) => !known.contains(l.id)).map((loan) {
    final rows = events.where((e) => e.loanId == loan.id).toList();
    final repaid = rows.where((e) => e.type == 'repayment').fold<int>(0, (sum, e) => sum + e.amountPaisa);
    return LoanView(
      id: loan.id,
      personId: loan.personId,
      personName: names[loan.personId] ?? '',
      direction: loan.direction,
      principalPaisa: loan.principalPaisa,
      remainingPaisa: loan.principalPaisa - repaid,
      pocketId: loan.pocketId,
      openedAt: _iso(loan.openedAt),
      dueAt: loan.dueAt != null && loan.dueAt != 0 ? _iso(loan.dueAt!) : null,
      status: loan.status,
      writer: loan.writer,
      events: rows.map(_event).toList(),
      pending: true,
    );
  });
  return [...adjusted, ...pending];
}

class DharTotals {
  const DharTotals({required this.given, required this.taken, required this.backIn, required this.backOut});
  final int given, taken, backIn, backOut;
}

/// রিপোর্ট ধার totals (web Reports.tsx `dharPaisa`; `given` can go negative, KI kept).
DharTotals dharPaisa(List<({String txnType, int amountPaisa})> items) {
  int of(String type) => items.where((i) => i.txnType == type).fold(0, (sum, i) => sum + i.amountPaisa);
  return DharTotals(
    given: of('LEND') - of('REPAY_IN'),
    taken: of('BORROW') - of('REPAY_OUT'),
    backIn: of('REPAY_IN'),
    backOut: of('REPAY_OUT'),
  );
}
