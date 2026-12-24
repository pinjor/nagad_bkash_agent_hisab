import 'package:flutter/material.dart';

import '../theme/hisab_colors.dart';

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
    'loan': HisabColors.owed,
    'mobile': HisabColors.phone,
  };

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: _colours[tone], shape: BoxShape.circle),
  );
}
