import '../../core/l10n/formats.dart';
import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/ui/components.dart';
import '../../core/ui/pull_refresh.dart';
import '../../core/ui/tokens.dart';
import 'report_cards.dart';
import 'report_logic.dart';
import 'report_stats.dart';
import '../../core/theme/hisab_palette.dart';

/// One day, narrowed to [stat] and the search. The owner gets the day's non-zero
/// totals as chips; a tap narrows the list to that total, a second tap clears it.
class DayDetail extends StatelessWidget {
  const DayDetail({
    super.key,
    required this.day,
    required this.filter,
    required this.stat,
    required this.digits,
    required this.historyOnly,
    required this.onStat,
    this.onOpen,
  });
  final ReportDay day;
  final ReportFilter filter;
  final String stat;
  final Digits digits;
  final bool historyOnly;
  final ValueChanged<String> onStat;

  /// Owner only: opens a line's detail (ADR-0017).
  final ValueChanged<ReportLine>? onOpen;

  @override
  Widget build(BuildContext context) {
    final lines = dayLines(day, stat, filter.query, digits);
    final statLabel = stat.isEmpty
        ? kindText(filter.kind)
        : (reportStats(const [], digits).where((r) => r.key == stat).firstOrNull?.label ?? kindText(filter.kind));
    final zero = taka(0, digits);
    final stats = historyOnly ? const <StatRow>[] : [for (final r in reportStats(day.lines, digits)) if (r.amount != zero) r];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          children: [
            Expanded(child: Text(formatDate(currentLang, day.date, DateStyle.longDate), style: context.hx.heading)),
            const SizedBox(width: 8),
            Text(tr('reports.027', {'p': formatNumber(countedLines(lines), digits)}), style: context.hx.label),
          ],
        ),
        ReportHint('${rangeLabel(filter)} · $statLabel · ${pocketText(filter.pocket)}'),
        if (stats.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in stats)
              StatChip(
                key: Key('stat-${day.date}-${r.key}'),
                row: r,
                on: r.key == stat,
                onTap: () => onStat(r.key == stat ? '' : r.key),
              ),
          ]),
        HisabCards(items: lines, digits: digits, onOpen: onOpen),
      ],
    );
  }
}

/// Quick time ranges above the report (আজ, ৭ দিন, ৩০ দিন, সব). A custom range marks none.
class RangeChips extends StatelessWidget {
  const RangeChips({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(spacing: 8, children: [
      for (final (id, label) in reportRanges)
        ChoiceChip(
          key: Key('range-$id'),
          label: Text(label),
          selected: value == id,
          showCheckmark: false,
          onSelected: (_) => onChanged(id),
          labelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: value == id ? context.hx.onBrand : context.hx.ink,
          ),
          selectedColor: context.hx.brand,
          backgroundColor: context.hx.surface,
          side: BorderSide(color: value == id ? context.hx.brand : context.hx.line),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        ),
    ]),
  );
}

/// The owner's এই সময়ে: the hint, then only the totals that are not zero.
class ReportSummary extends StatelessWidget {
  const ReportSummary({super.key, required this.items, required this.digits, required this.hint});
  final List<ReportLine> items;
  final Digits digits;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final zero = taka(0, digits);
    final rows = [for (final r in reportStats(items, digits)) if (r.amount != zero) r];
    return Material(
      color: context.hx.surface,
      borderRadius: Hx.surfaceRadius,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Hx.s4, Hx.s3, Hx.s4, Hx.s2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ReportHint(hint),
          for (final r in rows) ...[
            const Divider(height: 17),
            StatLine(r),
          ],
          const SizedBox(height: Hx.s2),
        ]),
      ),
    );
  }
}

/// One day in the list: its title and count; opens the day.
class DayRow extends StatelessWidget {
  const DayRow({super.key, required this.day, required this.digits, required this.onOpen});
  final ReportDay day;
  final Digits digits;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => HxRow(
    leading: const HxBadge(icon: 'chart-no-axes-combined', size: 36),
    title: formatDate(currentLang, day.date, DateStyle.longDate),
    trailing: Text(tr('reports.027', {'p': formatNumber(countedLines(day.lines), digits)}), style: context.hx.label),
    chevron: true,
    onTap: onOpen,
  );
}

/// A রিপোর্ট page; pulling it down syncs, then runs [onRefresh] (the page's own fetch).
class ReportPage extends StatelessWidget {
  const ReportPage({super.key, required this.children, this.onRefresh});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) => PullRefresh(
    then: onRefresh,
    child: ListView(
      physics: pullPhysics,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: children)],
    ),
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
    children: [Text(title, style: context.hx.heading), ...children],
  );
}

class ReportHint extends StatelessWidget {
  const ReportHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.hx.label);
}

class ReportEmpty extends StatelessWidget {
  const ReportEmpty(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => HxEmpty(icon: 'chart-no-axes-combined', title: text);
}
