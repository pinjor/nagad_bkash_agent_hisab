import '../l10n/text.dart';
import 'package:flutter/material.dart';

import '../theme/hisab_palette.dart';

/// `.pin-dots`: four circles, the first [filled] of them filled.
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.filled});
  final int filled;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('core.032'),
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
              color: i < filled ? context.hx.primary : Colors.transparent,
              border: Border.all(color: context.hx.primary, width: 2),
            ),
          ),
      ],
    ),
  );
}
