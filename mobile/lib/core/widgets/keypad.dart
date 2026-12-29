import '../l10n/text.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../money.dart';
import '../theme/hisab_colors.dart';
import '../theme/hisab_palette.dart';

/// On-screen number pad, ported from the web's Keypad.tsx.
/// Quick-add row (amounts only), keys 1–9, then C (clear), 0, ⌫ (delete one).
class Keypad extends StatelessWidget {
  const Keypad({
    super.key,
    required this.value,
    required this.onChanged,
    this.pin = false,
    this.digits = Digits.bn,
    this.max,
    this.quick,
    this.quickPerRow = 2,
    this.keyHeight = 52,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool pin;
  final Digits digits;
  final int? max;
  final List<int>? quick;

  /// How many quick amounts share a row.
  final int quickPerRow;

  /// The height of each key.
  final double keyHeight;

  List<int> get _jumps => quick ?? (pin ? const [] : const [100, 500, 1000, 5000]);
  int get _limit => max ?? (pin ? 4 : 10);

  void _append(String key) {
    if (value.length < _limit) onChanged(normalizeDigits(value + key));
  }

  void _jump(int n) => onChanged('${math.min(9999999999, (int.tryParse(value) ?? 0) + n)}');

  @override
  Widget build(BuildContext context) {
    Widget key(Widget child, VoidCallback onTap, {String? label}) => Semantics(
          label: label,
          button: true,
          excludeSemantics: label != null,
          child: Material(
            color: context.hx.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(HisabColors.radius),
              side: BorderSide(color: context.hx.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(HisabColors.radius),
              onTap: onTap,
              child: SizedBox(
                height: keyHeight,
                child: Center(
                  child: DefaultTextStyle.merge(
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: context.hx.foreground),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );

    Widget row(List<Widget> cells) => Row(
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: cells[i]),
            ],
          ],
        );

    final jumps = _jumps;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (jumps.isNotEmpty) ...[
          for (var i = 0; i < jumps.length; i += quickPerRow) ...[
            row([
              for (final n in jumps.skip(i).take(quickPerRow))
                OutlinedButton.icon(
                  onPressed: () => _jump(n),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(formatNumber(n, digits), style: const TextStyle(fontSize: 17)),
                ),
            ]),
            const SizedBox(height: 8),
          ],
        ],
        for (final r in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ]) ...[
          row([for (final n in r) key(Text(formatNumber(n, digits)), () => _append('$n'))]),
          const SizedBox(height: 8),
        ],
        row([
          key(const Text('C'), () => onChanged(''), label: tr('core.029')),
          key(Text(formatNumber(0, digits)), () => _append('0')),
          key(
            Icon(Icons.backspace_outlined, color: context.hx.foreground),
            () => onChanged(value.isEmpty ? '' : value.substring(0, value.length - 1)),
            label: tr('core.030'),
          ),
        ]),
      ],
    );
  }
}
