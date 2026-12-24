import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../khata/khata_logic.dart' show wrote;
import 'report_logic.dart';

/// Every line of the view, as rows in one surface (web `HisabCards`).
class HisabCards extends StatelessWidget {
  const HisabCards({super.key, required this.items, required this.digits});
  final List<ReportLine> items;
  final Digits digits;

  @override
  Widget build(BuildContext context) => items.isEmpty
      ? const SizedBox.shrink()
      : HxGroup(children: [for (final l in items) _HisabRow(line: l, digits: digits)]);
}

/// One line: pocket logo, title, `pocket · time · ফোনে আছে`, the writer; amount and kind on the right.
class _HisabRow extends StatelessWidget {
  const _HisabRow({required this.line, required this.digits});
  final ReportLine line;
  final Digits digits;

  @override
  Widget build(BuildContext context) {
    final pocket = seedPockets.where((p) => p.id == line.pocketId).firstOrNull?.nameBn ?? 'পকেট';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Hx.s4, vertical: Hx.s3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PocketAvatar(pocketId: line.pocketId, size: 38),
        const SizedBox(width: Hx.s3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text(lineTitle(line), style: Hx.bodyStrong),
            Text('$pocket · ${bnTime(line.createdAt)}${line.pending ? ' · ফোনে আছে' : ''}', style: Hx.caption),
            Text('লিখেছে ${wrote(line.actor)}', style: Hx.caption),
          ]),
        ),
        const SizedBox(width: Hx.s2),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, spacing: 4, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(taka(line.amountPaisa, digits), style: Hx.bodyStrong.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            KindChip(type: line.txnType),
          ]),
        ),
      ]),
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
