import 'package:flutter/material.dart';

import '../theme/hisab_palette.dart';

/// `.tone.<tone>`: the 10 px colour dot before a stat label.
class ToneDot extends StatelessWidget {
  const ToneDot(this.tone, {super.key});
  final String tone;

  static Color? _colour(String tone, HisabPalette p) => switch (tone) {
        'in' || 'cash' || 'repay-in' => p.cash,
        'out' || 'repay-out' => p.destructive,
        'bkash' => p.bkash,
        'nagad' => p.nagad,
        'rocket' => p.rocket,
        'flexi' => p.flexi,
        'pharma' => p.pharma,
        'lend' || 'loan' => p.owed,
        'borrow' => p.held,
        'mobile' => p.phone,
        _ => null,
      };

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: _colour(tone, context.hx), shape: BoxShape.circle),
  );
}
