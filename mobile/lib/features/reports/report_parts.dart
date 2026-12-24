import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/theme/hisab_colors.dart';
import 'report_cards.dart';
import 'report_logic.dart';
import 'report_stats.dart';

/// `.day-card.day-detail`: one day, narrowed to [stat] and the search.
class DayDetail extends StatelessWidget {
  const DayDetail({super.key, 
    required this.day,
    required this.filter,
    required this.stat,
    required this.digits,
    required this.historyOnly,
  });
  final ReportDay day;
  final ReportFilter filter;
  final String stat;
  final Digits digits;
  final bool historyOnly;

  @override
  Widget build(BuildContext context) {
    final lines = dayLines(day, stat, filter.query, digits);
    final statLabel = stat.isEmpty
        ? kindText(filter.kind)
        : (reportStats(const [], digits).where((r) => r.key == stat).firstOrNull?.label ?? kindText(filter.kind));
    const head = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          children: [
            Expanded(child: Text(bnDayTitle(day.date), style: head)),
            const SizedBox(width: 8),
            Text('${formatNumber(lines.length, digits)}টি হিসাব', style: const TextStyle(color: HisabColors.mutedForeground)),
          ],
        ),
        ReportHint('${rangeLabel(filter)} · $statLabel · ${pocketText(filter.pocket)}'),
        if (!historyOnly) DayRows(items: lines, digits: digits),
        HisabCards(items: lines, digits: digits),
      ],
    );
  }
}

class ReportPage extends StatelessWidget {
  const ReportPage({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    children: [Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: children)],
  );
}

/// `.settings-group` with its `h2`.
class ReportSection extends StatelessWidget {
  const ReportSection({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)), ...children],
  );
}

class ReportHint extends StatelessWidget {
  const ReportHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 15, color: HisabColors.mutedForeground));
}

class ReportEmpty extends StatelessWidget {
  const ReportEmpty(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
    child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: HisabColors.mutedForeground)),
  );
}
