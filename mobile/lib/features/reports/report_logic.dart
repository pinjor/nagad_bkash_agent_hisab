// রিপোর্ট rules, ported from src/features/reports/Reports.tsx.
import '../../core/l10n/formats.dart';
import '../../core/l10n/pocket_label.dart';
import '../../core/l10n/text.dart';
import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/db/local_store.dart';
import '../../core/ledger/ledger_view.dart';
import '../../core/money.dart';
import '../khata/khata_logic.dart' show wrote;

/// The time chips (web `ranges`).
/// রিপোর্ট opens on আজ (ADR-0015); সব মুছুন goes back to it.
const reportDefaultRange = 'today';

List<(String, String)> get reportRanges => [('today', tr('khata.027')), ('7', tr('khata.028')), ('30', tr('khata.029')), ('all', tr('khata.026'))];

/// The kind chips (web `kinds`).
List<(String, String)> get reportKinds => [
  ('', tr('reports.023')),
  ('CASH_IN', tr('entry.001')),
  ('CASH_OUT', tr('entry.002')),
  ('FLEXI', tr('pocket.FLEXI')),
  ('LEND', tr('home.006')),
  ('BORROW', tr('home.007')),
  ('REPAY', tr('khata.003')),
];

/// A line's kind chip text (web `kindLabel`).
Map<String, String> get kindLabel => {
  'CASH_IN': tr('entry.001'),
  'CASH_OUT': tr('entry.002'),
  'FLEXI': tr('pocket.FLEXI'),
  'LEND': tr('home.006'),
  'BORROW': tr('home.007'),
  'REPAY_IN': tr('khata.020'),
  'REPAY_OUT': tr('khata.021'),
};


/// A local row and its day (web `local` rows carry `date`).
class PendingLine {
  const PendingLine({required this.date, required this.line});
  final String date;
  final ReportLine line;
}

/// Local rows not yet on the server: active, not OPENING (web `local`).
List<PendingLine> pendingReportLines(LocalSnapshot snap) => [
      for (final txn in snap.transactions.where((t) => t.status == 'active' && t.txnType != 'OPENING'))
        () {
          final own = snap.legs.where((l) => l.txnId == txn.id).toList();
          final negative = own.where((l) => l.amountPaisa < 0);
          final from = negative.isNotEmpty ? negative.first : (own.isEmpty ? null : own.first);
          return PendingLine(
            date: txn.date,
            line: ReportLine(
              id: txn.id,
              txnType: txn.txnType,
              amountPaisa: txn.amountPaisa,
              createdAt: DateTime.fromMillisecondsSinceEpoch(txn.createdAt, isUtc: true).toIso8601String(),
              actor: txn.writer,
              party: txn.party,
              pocketId: from?.pocketId ?? '',
              phone: txn.phone,
              pending: true,
            ),
          );
        }(),
    ];

/// The report filter. `query` is the search box; `on` ignores it (web `filtersOn`).
class ReportFilter {
  const ReportFilter({this.range = reportDefaultRange, this.kind = '', this.pocket = '', this.from = '', this.to = '', this.query = ''});
  final String range, kind, pocket, from, to, query;

  bool get on => range != reportDefaultRange || kind.isNotEmpty || pocket.isNotEmpty || from.isNotEmpty || to.isNotEmpty;

  ReportFilter copyWith({String? range, String? kind, String? pocket, String? from, String? to, String? query}) =>
      ReportFilter(
        range: range ?? this.range,
        kind: kind ?? this.kind,
        pocket: pocket ?? this.pocket,
        from: from ?? this.from,
        to: to ?? this.to,
        query: query ?? this.query,
      );
}

/// Web `inRange`: dates win; all/custom match every day; else today back 0/6/29 days.
bool inReportRange(String date, ReportFilter f, {String? today}) {
  if (f.from.isNotEmpty || f.to.isNotEmpty) {
    return (f.from.isEmpty || date.compareTo(f.from) >= 0) && (f.to.isEmpty || date.compareTo(f.to) <= 0);
  }
  if (f.range == 'all' || f.range == 'custom') return true;
  final now = today ?? dhakaToday();
  final back = f.range == 'today' ? 0 : f.range == '30' ? 29 : 6;
  return date.compareTo(daysBefore(now, back)) >= 0 && date.compareTo(now) <= 0;
}

/// Web `matchesKind`: `REPAY` covers both repay types.
bool matchesKind(String type, String kind) {
  if (kind.isEmpty) return true;
  if (kind == 'REPAY') return type == 'REPAY_IN' || type == 'REPAY_OUT';
  return type == kind;
}

/// Server days merged with pending lines (web `days`): pending first, newest day first.
List<ReportDay> mergeReportDays(List<ReportDay> server, List<PendingLine> pending, ReportFilter f, {String? today}) {
  final kept = pending
      .where((p) =>
          inReportRange(p.date, f, today: today) &&
          matchesKind(p.line.txnType, f.kind) &&
          (f.pocket.isEmpty || p.line.pocketId == f.pocket))
      .toList();
  final seen = {for (final p in kept) p.line.id};
  List<ReportLine> on(String date) => [for (final p in kept.where((p) => p.date == date)) p.line];
  final days = [
    for (final day in server.where((d) => inReportRange(d.date, f, today: today)))
      ReportDay(date: day.date, lines: [...on(day.date), ...day.lines.where((l) => !seen.contains(l.id))]),
  ];
  for (final p in kept) {
    if (days.any((d) => d.date == p.date)) continue;
    days.add(ReportDay(date: p.date, lines: on(p.date)));
  }
  days.sort((a, b) => b.date.compareTo(a.date));
  return days;
}

// Web `lineBits`: what a line's search looks at.
List<Object?> _lineBits(ReportLine l, Digits digits) => [
      kindLabel[l.txnType],
      pocketLabel(l.pocketId),
      l.phone,
      l.party,
      wrote(l.actor),
      l.pending ? tr('reports.024') : '',
      formatDate(currentLang, l.createdAt, DateStyle.time),
      taka(l.amountPaisa, digits),
    ];

/// Web `listed`: a day-title match keeps the day whole; otherwise only matching lines.
List<ReportDay> searchDays(List<ReportDay> days, String query, Digits digits) => [
      for (final day in days)
        if (matchesQuery(query, [formatDate(currentLang, day.date, DateStyle.longDate)]))
          day
        else
          ReportDay(
            date: day.date,
            lines: day.lines.where((l) => matchesQuery(query, [formatDate(currentLang, day.date, DateStyle.longDate), ..._lineBits(l, digits)])).toList(),
          ),
    ].where((d) => query.trim().isEmpty || d.lines.isNotEmpty).toList();

/// Web `chosenLines`: one day's lines for a stat (`''`, a type, or `pocket:<id>`) and the search.
List<ReportLine> dayLines(ReportDay day, String stat, String query, Digits digits) => day.lines
    .where((l) =>
        (stat.isEmpty || (stat.startsWith('pocket:') ? l.pocketId == stat.substring(7) : l.txnType == stat)) &&
        matchesQuery(query, [formatDate(currentLang, day.date, DateStyle.longDate), ..._lineBits(l, digits)]))
    .toList();

/// The amount colour of a stat (web `money-gave` / `money-took` / none).
enum MoneyTone { none, gave, took }

/// One report total (web `stats` row).
class StatRow {
  const StatRow(this.key, this.tone, this.label, this.amount, this.money);
  final String key, tone, label, amount;
  final MoneyTone money;
}

/// How many lines count: a বাতিল line is shown but never counted (ADR-0017).
int countedLines(Iterable<ReportLine> lines) => lines.where((l) => !l.isVoid).length;

/// The 13 totals, in the web's order (web `stats`). FLEXI sums FLEXI lines: always ৳ ০ (KI-03).
/// বাতিল lines are left out (ADR-0017).
List<StatRow> reportStats(List<ReportLine> all, Digits digits) {
  final items = [for (final l in all) if (!l.isVoid) l];
  final dhar = dharPaisa([for (final l in items) (txnType: l.txnType, amountPaisa: l.amountPaisa)]);
  int sum(String type) => items.where((l) => l.txnType == type).fold(0, (t, l) => t + l.amountPaisa);
  int pocket(String id) => items.where((l) => l.pocketId == id).fold(0, (t, l) => t + l.amountPaisa);
  String t(int paisa) => taka(paisa, digits);
  const n = MoneyTone.none;
  return [
    StatRow('CASH_IN', 'in', tr('reports.025'), t(sum('CASH_IN')), MoneyTone.gave),
    StatRow('CASH_OUT', 'out', tr('reports.026'), t(sum('CASH_OUT')), MoneyTone.took),
    StatRow('pocket:CASH', 'cash', tr('pocket.CASH'), t(pocket('CASH')), n),
    StatRow('pocket:BKASH', 'bkash', tr('pocket.BKASH'), t(pocket('BKASH')), n),
    StatRow('pocket:NAGAD', 'nagad', tr('pocket.NAGAD'), t(pocket('NAGAD')), n),
    StatRow('pocket:ROCKET', 'rocket', tr('pocket.ROCKET'), t(pocket('ROCKET')), n),
    StatRow('FLEXI', 'flexi', tr('pocket.FLEXI'), t(sum('FLEXI')), n),
    StatRow('pocket:PHARMA', 'pharma', tr('pocket.PHARMA'), t(pocket('PHARMA')), n),
    StatRow('LEND', 'lend', tr('home.006'), t(dhar.given), MoneyTone.gave),
    StatRow('BORROW', 'borrow', tr('home.007'), t(dhar.taken), MoneyTone.took),
    StatRow('REPAY_IN', 'repay-in', tr('khata.020'), t(dhar.backIn), MoneyTone.gave),
    StatRow('REPAY_OUT', 'repay-out', tr('khata.021'), t(dhar.backOut), MoneyTone.took),
    StatRow('pocket:MOBILE', 'mobile', tr('pocket.MOBILE'), t(pocket('MOBILE')), n),
  ];
}

const _loanKeys = ['LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT'];

/// Web `splitStats`: the 8 plain rows, the 4 loan rows, and mobile.
({List<StatRow> rest, List<StatRow> loans, StatRow mobile}) splitStats(List<ReportLine> items, Digits digits) {
  final rows = reportStats(items, digits);
  return (
    rest: rows.where((r) => !_loanKeys.contains(r.key) && r.key != 'pocket:MOBILE').toList(),
    loans: [for (final k in _loanKeys) rows.firstWhere((r) => r.key == k)],
    mobile: rows.firstWhere((r) => r.key == 'pocket:MOBILE'),
  );
}

const _dharTypes = {'LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT'};

/// A line card's title (web `lineTitle`).
String lineTitle(ReportLine l) {
  if (_dharTypes.contains(l.txnType) || l.pocketId == 'PHARMA' || l.pocketId == 'MOBILE') {
    final party = l.party.trim();
    return party.isEmpty ? tr('khata.002') : party;
  }
  final phone = l.phone.trim();
  return phone.isEmpty ? tr('khata.007') : phone;
}

/// A line's kind chip colour (web `chipClass`).
String chipTone(String type) => switch (type) {
      'LEND' => 'lend',
      'BORROW' => 'borrow',
      'REPAY_IN' || 'CASH_IN' => 'repay-in',
      'FLEXI' => 'flexi',
      _ => 'repay-out',
    };

/// Web `rangeLabel`.
String rangeLabel(ReportFilter f) {
  if (f.from.isNotEmpty || f.to.isNotEmpty) {
    return '${f.from.isEmpty ? '…' : f.from} – ${f.to.isEmpty ? '…' : f.to}';
  }
  for (final (id, label) in reportRanges) {
    if (id == f.range) return label;
  }
  return '';
}

/// Web `kindText`.
String kindText(String kind) {
  for (final (id, label) in reportKinds) {
    if (id == kind) return label;
  }
  return tr('reports.023');
}

/// Web `pocketText`.
String pocketText(String pocket) => pocket.isEmpty ? tr('reports.022') : (pocketLabel(pocket) ?? tr('home.011'));
