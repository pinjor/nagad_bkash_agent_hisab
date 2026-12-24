import 'package:flutter/material.dart';

import '../theme/hisab_colors.dart';
import '../theme/hisab_theme.dart';

/// The web's `.pocket-circle`: a round bubble with a mark, the name, and an optional
/// amount. [tone] tints the bubble; [selected] fills it (entry and khata pickers).
class PocketCircle extends StatelessWidget {
  const PocketCircle({
    super.key,
    required this.mark,
    required this.name,
    this.amount,
    this.amountColor,
    this.tone,
    this.selected = false,
    this.onTap,
  });

  final Widget mark;
  final String name;
  final String? amount;
  final Color? amountColor;
  final Color? tone;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fill = selected ? (tone ?? HisabColors.primary) : (tone == null ? Colors.transparent : bubbleTint(tone!));
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
                alignment: Alignment.center,
                child: IconTheme.merge(
                  data: IconThemeData(color: selected ? Colors.white : (tone ?? HisabColors.primary)),
                  child: mark,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name,
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              if (amount != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(amount!,
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600, color: amountColor ?? HisabColors.foreground)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lays [children] out [columns] to a row, like the web's `.pocket-circles` grid.
class CircleGrid extends StatelessWidget {
  const CircleGrid({super.key, required this.children, this.columns = 4});
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < children.length; i += columns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var j = i; j < i + columns; j++)
                  Expanded(child: j < children.length ? children[j] : const SizedBox()),
              ],
            ),
        ],
      );
}
