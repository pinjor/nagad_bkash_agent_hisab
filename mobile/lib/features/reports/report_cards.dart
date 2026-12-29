import '../../core/l10n/formats.dart';
import '../../core/l10n/pocket_label.dart';
import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../khata/khata_logic.dart' show wrote;
import 'report_logic.dart';
import '../../core/theme/hisab_palette.dart';

/// Every line of the view, as rows in one surface (web `HisabCards`).
/// With [onOpen] (owner only, ADR-0017) a server line opens its detail; a phone-only line doesn't.
class HisabCards extends StatelessWidget {
  const HisabCards({super.key, required this.items, required this.digits, this.onOpen});
  final List<ReportLine> items;
  final Digits digits;
  final ValueChanged<ReportLine>? onOpen;

  @override
  Widget build(BuildContext context) => items.isEmpty
      ? const SizedBox.shrink()
      : HxGroup(children: [
          for (final l in items)
            onOpen == null || l.pending
                ? HisabRow(line: l, digits: digits)
                : InkWell(key: Key('line-${l.id}'), onTap: () => onOpen!(l), child: HisabRow(line: l, digits: digits)),
        ]);
}

/// One line: pocket logo, title, `pocket · time · ফোনে আছে`, the writer; amount and kind on the right.
/// A বাতিল line is faded with its amount struck through and a `বাতিল` badge; an edited one says so.
class HisabRow extends StatelessWidget {
  const HisabRow({super.key, required this.line, required this.digits});
  final ReportLine line;
  final Digits digits;

  @override
  Widget build(BuildContext context) {
    final pocket = pocketLabel(line.pocketId) ?? tr('home.011');
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Hx.s4, vertical: Hx.s3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PocketAvatar(pocketId: line.pocketId, size: 38),
        const SizedBox(width: Hx.s3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text(lineTitle(line), style: context.hx.bodyStrong),
            Text('$pocket · ${formatDate(currentLang, line.createdAt, DateStyle.time)}${line.pending ? ' · ${tr('reports.024')}' : ''}', style: context.hx.caption),
            Text(tr('reports.018', {'p': wrote(line.actor)}), style: context.hx.caption),
            if (line.isVoid) LineMark(tr('reports.019'), colour: context.hx.destructive),
            if (!line.isVoid && line.edited) LineMark(tr('reports.020')),
          ]),
        ),
        const SizedBox(width: Hx.s2),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, spacing: 4, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                taka(line.amountPaisa, digits),
                style: context.hx.bodyStrong.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  decoration: line.isVoid ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            KindChip(type: line.txnType),
          ]),
        ),
      ]),
    );
    return line.isVoid ? Opacity(opacity: .6, child: row) : row;
  }
}

/// A small pill under a line: `বাতিল` or `এডিট হয়েছে` (web `.line-mark`).
class LineMark extends StatelessWidget {
  const LineMark(this.text, {super.key, this.colour});
  final String text;

  /// Defaults to the muted text colour.
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final colour = this.colour ?? context.hx.mutedForeground;
    return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: BoxDecoration(
      color: Color.alphaBlend(colour.withValues(alpha: .12), context.hx.card),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colour)),
  );
  }
}

/// `.loan-way.<chipTone>`: the kind pill on a card.
class KindChip extends StatelessWidget {
  const KindChip({super.key, required this.type});
  final String type;

  static Color _colour(String tone, HisabPalette p) => switch (tone) {
        'lend' => p.owed,
        'borrow' => p.held,
        'repay-in' => p.cash,
        'repay-out' => p.destructive,
        _ => p.flexi,
      };

  @override
  Widget build(BuildContext context) {
    final colour = _colour(chipTone(type), context.hx);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Color.alphaBlend(colour.withValues(alpha: .14), context.hx.card),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(kindLabel[type] ?? type, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colour)),
    );
  }
}
