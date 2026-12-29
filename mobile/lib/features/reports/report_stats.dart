import 'package:flutter/material.dart';

import '../../core/widgets/tone_dot.dart';
import 'report_logic.dart';
import '../../core/theme/hisab_palette.dart';

/// The colour of a stat amount (`.money-gave` / `.money-took`).
Color? moneyColour(MoneyTone tone, HisabPalette p) => switch (tone) {
  MoneyTone.gave => p.moneyGave,
  MoneyTone.took => p.moneyTook,
  MoneyTone.none => null,
};

const _label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
TextStyle _amount(StatRow r, HisabPalette p) => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: moneyColour(r.money, p));

/// A stat amount on one line: it shrinks to fit rather than break inside the number.
class _Amount extends StatelessWidget {
  const _Amount(this.row);
  final StatRow row;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(row.amount, maxLines: 1, style: _amount(row, context.hx)),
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

/// A day total as a chip: dot, label, amount. [on] when the list is narrowed to it.
class StatChip extends StatelessWidget {
  const StatChip({super.key, required this.row, required this.on, required this.onTap});
  final StatRow row;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(side: BorderSide(color: on ? context.hx.primary : context.hx.border, width: on ? 2 : 1));
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? context.hx.brandSoft : context.hx.card,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
              ToneDot(row.tone),
              Flexible(child: Text(row.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(row.amount, style: _amount(row, context.hx).copyWith(fontSize: 14))),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
