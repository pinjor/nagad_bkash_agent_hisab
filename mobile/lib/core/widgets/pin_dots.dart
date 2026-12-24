import 'package:flutter/material.dart';

import '../theme/hisab_colors.dart';

/// `.pin-dots`: four circles, the first [filled] of them filled.
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.filled});
  final int filled;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'পিন',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            width: 16,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < filled ? HisabColors.primary : Colors.transparent,
              border: Border.all(color: HisabColors.primary, width: 2),
            ),
          ),
      ],
    ),
  );
}
