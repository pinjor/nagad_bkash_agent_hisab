// খাতা rules, ported from the web's People.tsx (groups, filters, brief, status).
import '../../core/dates.dart';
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
  });
  final String id, name, phone, writer;
  final List<LoanView> loans;

  KhataGroup withLoans(List<LoanView> loans) =>
      KhataGroup(id: id, name: name, phone: phone, writer: writer, loans: loans);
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
  return clean.isEmpty ? 'কে লিখেছে জানা নেই' : clean;
}

String loanStatusText(LoanView loan) => loan.pending
    ? 'ফোনে আছে, পরে যাবে'
    : loan.status == 'closed'
    ? 'শোধ হয়ে গেছে'
    : loan.status == 'partial'
    ? 'কিছু ফিরেছে'
    : 'এখনো খোলা';

String loanWay(String direction) => direction == 'lend' ? 'আমি দিয়েছি' : 'আমি নিয়েছি';

/// Pockets a loan can use: never PHARMA or MOBILE, and no FLEXI for a borrow.
List<Pocket> loanPockets(String direction) => seedPockets
    .where((p) => p.id != 'PHARMA' && p.id != 'MOBILE' && !(direction == 'borrow' && p.id == 'FLEXI'))
    .toList();

/// People first (in order), then people known only from a loan, named by the loan.
List<KhataGroup> khataGroups(KhataData data) {
  final groups = <String, KhataGroup>{
    for (final p in data.people) p.id: KhataGroup(id: p.id, name: p.name, phone: p.phone, writer: p.writer, loans: []),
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
  if (group.loans.isEmpty) return 'এখনো ধার নেই';
  int left(String direction) =>
      group.loans.where((l) => l.direction == direction).fold(0, (sum, l) => sum + l.remainingPaisa);
  final lend = left('lend');
  final borrow = left('borrow');
  final bits = [
    if (lend != 0) 'দিয়েছি বাকি ${taka(lend, digits)}',
    if (borrow != 0) 'নিয়েছি বাকি ${taka(borrow, digits)}',
  ];
  return bits.isEmpty ? 'শোধ হয়ে গেছে' : bits.join(' · ');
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
  bnStamp(loan.openedAt),
  loan.dueAt != null ? bnStamp(loan.dueAt!) : 'ফেরতের দিন ঠিক নেই',
  for (final e in loan.events) '${taka(e.amountPaisa, digits)} ${bnStamp(e.at)} ${wrote(e.writer)}',
];

/// পরবর্তী on the loan form (People.tsx `reviewLoan`), in the web's order; '' = ok.
String loanReviewProblem({
  required String amount,
  required String personId,
  required String direction,
  required int balance,
}) {
  final principal = tryPaisa(amount);
  if (principal == null) return 'সঠিক টাকা লিখুন';
  if (personId.isEmpty) return 'আগে নাম বেছে নিন';
  if (principal == 0) return 'টাকার পরিমাণ দিন';
  if (direction == 'lend' && principal > balance) return 'ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না';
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
  if (principal == null) return 'সঠিক টাকা লিখুন';
  if (personId.isEmpty || principal == 0) return 'আগে নাম বেছে নিন, তারপর টাকার পরিমাণ দিন';
  if (direction == 'lend' && principal > balance) return 'ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না';
  if (!loanPockets(direction).any((p) => p.id == pocket)) return 'এই পকেট এখানে যায় না';
  return '';
}

/// A `YYYY-MM-DD` day as the web's date input shows it (`MM/DD/YYYY`).
String dateInputText(String ymd) =>
    ymd.length == 10 ? '${ymd.substring(5, 7)}/${ymd.substring(8, 10)}/${ymd.substring(0, 4)}' : 'mm/dd/yyyy';
