import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/pocket_mark.dart';
import '../khata/khata_logic.dart' show wrote;
import 'report_logic.dart';
import 'report_stats.dart';

/// `.hisab-cards`: one card per line (web `HisabCards`).
class HisabCards extends StatelessWidget {
  const HisabCards({super.key, required this.items, required this.digits});
  final List<ReportLine> items;
  final Digits digits;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [for (final l in items) _HisabCard(line: l, digits: digits)],
  );
}

class _HisabCard extends StatelessWidget {
  const _HisabCard({required this.line, required this.digits});
  final ReportLine line;
  final Digits digits;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: HisabColors.mutedForeground);
    final pocket = seedPockets.where((p) => p.id == line.pocketId).firstOrNull?.nameBn ?? 'পকেট';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: HisabColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HisabColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(lineTitle(line), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.25)),
              ),
              const SizedBox(width: 8),
              KindChip(type: line.txnType),
            ],
          ),
          Text(taka(line.amountPaisa, digits), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          Row(
            children: [
              PocketMark(pocketId: line.pocketId, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text('$pocket · ${bnTime(line.createdAt)}${line.pending ? ' · ফোনে আছে' : ''}', style: muted),
              ),
            ],
          ),
          Text('লিখেছে ${wrote(line.actor)}', style: muted),
        ],
      ),
    );
  }
}

/// `.loan-way.<chipTone>`: the kind pill on a card.
class KindChip extends StatelessWidget {
  const KindChip({super.key, required this.type});
  final String type;

  static const _colours = {
    'lend': HisabColors.owed,
    'borrow': HisabColors.held,
    'repay-in': HisabColors.cash,
    'repay-out': HisabColors.destructive,
    'flexi': HisabColors.flexi,
  };

  @override
  Widget build(BuildContext context) {
    final colour = _colours[chipTone(type)]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Color.alphaBlend(colour.withValues(alpha: .14), HisabColors.card),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(kindLabel[type] ?? type, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colour)),
    );
  }
}

/// `.day-card.day-summary`: the day head (title, count) and, for the owner, its stat grid.
class DayCard extends StatelessWidget {
  const DayCard({super.key, required this.day, required this.digits, required this.showStats, required this.onOpen});
  final ReportDay day;
  final Digits digits;
  final bool showStats;

  /// Opens the day, narrowed to a stat key ('' = every line).
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: HisabColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HisabColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          OutlinedBox(
            onTap: () => onOpen(''),
            child: Row(
              children: [
                Expanded(
                  child: Text(bnDayTitle(day.date), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                Text(
                  '${formatNumber(day.lines.length, digits)}টি হিসাব',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const HisabIcon('chevron-right', size: 18, color: HisabColors.mutedForeground),
              ],
            ),
          ),
          if (showStats) StatGrid(date: day.date, items: day.lines, digits: digits, onOpen: onOpen),
        ],
      ),
    );
  }
}
