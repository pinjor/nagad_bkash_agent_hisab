import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/theme/hisab_theme.dart';
import '../../core/widgets/hisab_icon.dart';
import 'report_logic.dart';

/// `.tone.<tone>`: the 10 px colour dot before a stat label.
class ToneDot extends StatelessWidget {
  const ToneDot(this.tone, {super.key});
  final String tone;

  static const _colours = {
    'in': HisabColors.cash,
    'out': HisabColors.destructive,
    'cash': HisabColors.cash,
    'bkash': HisabColors.bkash,
    'nagad': HisabColors.nagad,
    'rocket': HisabColors.rocket,
    'flexi': HisabColors.flexi,
    'pharma': HisabColors.pharma,
    'lend': HisabColors.owed,
    'borrow': HisabColors.held,
    'repay-in': HisabColors.cash,
    'repay-out': HisabColors.destructive,
    'mobile': HisabColors.phone,
  };

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: _colours[tone], shape: BoxShape.circle),
  );
}

/// The colour of a stat amount (`.money-gave` / `.money-took`).
Color? moneyColour(MoneyTone tone) => switch (tone) {
  MoneyTone.gave => moneyGave,
  MoneyTone.took => moneyTook,
  MoneyTone.none => null,
};

/// A bordered, tappable box (`.day-open`, `.stat-grid button`).
class OutlinedBox extends StatelessWidget {
  const OutlinedBox({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: HisabColors.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: HisabColors.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: child),
    ),
  );
}

const _label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
TextStyle _amount(StatRow r) => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: moneyColour(r.money));

/// A stat amount on one line: it shrinks to fit rather than break inside the number.
class _Amount extends StatelessWidget {
  const _Amount(this.row);
  final StatRow row;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(row.amount, maxLines: 1, style: _amount(row)),
  );
}

/// The dot and the label of a stat.
class _StatLabel extends StatelessWidget {
  const _StatLabel(this.row);
  final StatRow row;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ToneDot(row.tone),
      const SizedBox(width: 6),
      Flexible(child: Text(row.label, style: _label)),
    ],
  );
}

/// Label and amount: side by side when they fit, else the amount wraps under the label.
class StatLine extends StatelessWidget {
  const StatLine(this.row, {super.key});
  final StatRow row;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 2,
    children: [_StatLabel(row), _Amount(row)],
  );
}

/// Rows of up to two cells (web `.report-table` and `.stat-grid` order): the 8 plain
/// stats in pairs, the loans 2 + 2, then mobile alone.
List<List<StatRow>> statPairs(List<ReportLine> items, Digits digits) {
  final s = splitStats(items, digits);
  return [
    for (var i = 0; i < s.rest.length; i += 2) s.rest.sublist(i, i + 2),
    s.loans.sublist(0, 2),
    s.loans.sublist(2),
    [s.mobile],
  ];
}

/// The owner's `এই সময়ে` table.
class ReportTable extends StatelessWidget {
  const ReportTable({super.key, required this.items, required this.digits});
  final List<ReportLine> items;
  final Digits digits;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: HisabColors.border);
    Widget cell(StatRow? r, {bool left = false}) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: r == null ? BorderSide.none : line, right: left ? line : BorderSide.none)),
        child: r == null ? const SizedBox.shrink() : StatLine(r),
      ),
    );
    return Column(
      children: [
        for (final pair in statPairs(items, digits))
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [cell(pair[0], left: true), cell(pair.length > 1 ? pair[1] : null)],
            ),
          ),
      ],
    );
  }
}

/// A day card's stat buttons. KI-12 fix: the amount sits on its own line under the label.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.date, required this.items, required this.digits, required this.onOpen});
  final String date;
  final List<ReportLine> items;
  final Digits digits;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    Widget button(StatRow r) => Expanded(
      child: OutlinedBox(
        key: Key('stat-$date-${r.key}'),
        onTap: () => onOpen(r.key),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            _StatLabel(r),
            Row(
              children: [
                Flexible(child: _Amount(r)),
                const HisabIcon('chevron-right', size: 16, color: HisabColors.mutedForeground),
              ],
            ),
          ],
        ),
      ),
    );
    return Column(
      spacing: 8,
      children: [
        for (final pair in statPairs(items, digits))
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [button(pair[0]), if (pair.length > 1) button(pair[1]) else const Spacer()],
            ),
          ),
      ],
    );
  }
}

/// The day detail's stat rows (web `.day-rows`), owner only.
class DayRows extends StatelessWidget {
  const DayRows({super.key, required this.items, required this.digits});
  final List<ReportLine> items;
  final Digits digits;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [for (final r in reportStats(items, digits)) StatLine(r)],
  );
}
