// খাতা rules, ported from the web's People.tsx (groups, filters, brief, status).
import '../../core/l10n/formats.dart';
import '../../core/l10n/text.dart';
import '../../core/ledger/ledger_view.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import 'khata_data.dart';

/// A person with their loans (People.tsx `groups`).
class KhataGroup {
  const KhataGroup({
    required this.id,
    required this.name,
    required this.phone,
    required this.writer,
    required this.loans,
    this.pending = false,
  });
  final String id, name, phone, writer;
  final List<LoanView> loans;

  /// The person is still only on this phone: no owner এডিট / মুছুন yet.
  final bool pending;

  KhataGroup withLoans(List<LoanView> loans) =>
      KhataGroup(id: id, name: name, phone: phone, writer: writer, loans: loans, pending: pending);
}

/// The khata filter sheet's choices. [when] is `all`, `today`, `7` or `30`;
/// [from]/[to] are `YYYY-MM-DD` and override it.
class KhataFilter {
  const KhataFilter({this.way = '', this.state = '', this.when = 'all', this.from = '', this.to = '', this.query = ''});
  final String way, state, when, from, to, query;

  /// Whether a loan filter is set (the search alone does not count).
  bool get on => way.isNotEmpty || state.isNotEmpty || when != 'all' || from.isNotEmpty || to.isNotEmpty;

  KhataFilter copyWith({String? way, String? state, String? when, String? from, String? to, String? query}) =>
      KhataFilter(
        way: way ?? this.way,
        state: state ?? this.state,
        when: when ?? this.when,
        from: from ?? this.from,
        to: to ?? this.to,
        query: query ?? this.query,
      );
}

/// The writer's name, or `কে লিখেছে জানা নেই`.
String wrote(String? name) {
  final clean = (name ?? '').trim();
  return clean.isEmpty ? tr('khata.043') : clean;
}

String loanStatusText(LoanView loan) => loan.pending
    ? tr('khata.044')
    : loan.status == 'closed'
    ? tr('khata.037')
    : loan.status == 'partial'
    ? tr('khata.036')
    : tr('khata.035');

String loanWay(String direction) => direction == 'lend' ? tr('khata.032') : tr('khata.033');

/// Pockets a loan can use: never PHARMA or MOBILE, and no FLEXI for a borrow.
List<Pocket> loanPockets(String direction) => seedPockets
    .where((p) => p.id != 'PHARMA' && p.id != 'MOBILE' && !(direction == 'borrow' && p.id == 'FLEXI'))
    .toList();

/// People first (in order), then people known only from a loan, named by the loan.
List<KhataGroup> khataGroups(KhataData data) {
  final groups = <String, KhataGroup>{
    for (final p in data.people) p.id: KhataGroup(id: p.id, name: p.name, phone: p.phone, writer: p.writer, loans: [], pending: p.pending),
  };
  for (final loan in data.loans) {
    final group = groups.putIfAbsent(
      loan.personId,
      () => KhataGroup(id: loan.personId, name: loan.personName, phone: '', writer: '', loans: []),
    );
    group.loans.add(loan);
  }
  return groups.values.toList();
}

/// The list line under a name: what is still owed each way.
String khataBrief(KhataGroup group, Digits digits) {
  if (group.loans.isEmpty) return tr('khata.045');
  int left(String direction) =>
      group.loans.where((l) => l.direction == direction).fold(0, (sum, l) => sum + l.remainingPaisa);
  final lend = left('lend');
  final borrow = left('borrow');
  final bits = [
    if (lend != 0) tr('khata.046', {'p': taka(lend, digits)}),
    if (borrow != 0) tr('khata.047', {'p': taka(borrow, digits)}),
  ];
  return bits.isEmpty ? tr('khata.037') : bits.join(' · ');
}

/// The groups and loans the list shows for [filter] (People.tsx `listed`).
List<KhataGroup> listKhata(List<KhataGroup> groups, KhataFilter filter, Digits digits, {DateTime? now}) {
  final q = filter.query;
  final out = <KhataGroup>[];
  for (final group in groups) {
    final personHit = matchesQuery(q, [group.name, group.phone]);
    final loans = group.loans.where((loan) {
      if (filter.way.isNotEmpty && loan.direction != filter.way) return false;
      if (filter.state.isNotEmpty && loan.status != filter.state) return false;
      final opened = DateTime.parse(loan.openedAt);
      if (filter.from.isNotEmpty || filter.to.isNotEmpty) {
        if (!inDateSpan(opened, filter.from, filter.to)) return false;
      } else if (!inDhakaWindow(opened, filter.when, now: now)) {
        return false;
      }
      return personHit || matchesQuery(q, _loanText(group, loan, digits));
    }).toList();
    final keep = filter.on ? loans.isNotEmpty : personHit || loans.isNotEmpty;
    if (keep) out.add(group.withLoans(loans));
  }
  return out;
}

List<Object?> _loanText(KhataGroup group, LoanView loan, Digits digits) => [
  group.name,
  group.phone,
  wrote(group.writer),
  wrote(loan.writer),
  loanWay(loan.direction),
  loanStatusText(loan),
  taka(loan.remainingPaisa, digits),
  taka(loan.principalPaisa, digits),
  formatDate(currentLang, loan.openedAt, DateStyle.stamp),
  loan.dueAt != null ? formatDate(currentLang, loan.dueAt!, DateStyle.stamp) : tr('khata.048'),
  for (final e in loan.events) '${taka(e.amountPaisa, digits)} ${formatDate(currentLang, e.at, DateStyle.stamp)} ${wrote(e.writer)}',
];

/// পরবর্তী on the loan form (People.tsx `reviewLoan`), in the web's order; '' = ok.
String loanReviewProblem({
  required String amount,
  required String personId,
  required String direction,
  required int balance,
}) {
  final principal = tryPaisa(amount);
  if (principal == null) return tr('core.008');
  if (personId.isEmpty) return tr('khata.049');
  if (principal == 0) return tr('entry.003');
  if (direction == 'lend' && principal > balance) return tr('entry.004');
  return '';
}

/// সেভ করুন on the loan summary (People.tsx `addLoan`), checked again; '' = ok.
String loanSaveProblem({
  required String amount,
  required String personId,
  required String direction,
  required String pocket,
  required int balance,
}) {
  final principal = tryPaisa(amount);
  if (principal == null) return tr('core.008');
  if (personId.isEmpty || principal == 0) return tr('khata.050');
  if (direction == 'lend' && principal > balance) return tr('entry.004');
  if (!loanPockets(direction).any((p) => p.id == pocket)) return tr('khata.051');
  return '';
}
