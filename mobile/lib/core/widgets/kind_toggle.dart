import '../l10n/text.dart';
import 'package:flutter/material.dart';

import '../theme/hisab_palette.dart';

/// The entry kind switch (web `.send-kinds`), drawn as a segmented control: a sunk
/// track with the chosen kind raised in white, its label green for money in and red
/// for money out. Each item is `(id, label, isIn)`.
class KindToggle extends StatelessWidget {
  const KindToggle({super.key, required this.items, required this.value, required this.onChanged, this.neutral = false});

  final List<(String, String, bool)> items;
  final String value;
  final ValueChanged<String> onChanged;

  /// Tabs rather than money kinds: brand label, no direction arrow.
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tr('core.031'),
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: context.hx.surfaceSunk, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [for (final item in items) Expanded(child: _segment(context, item))]),
      ),
    );
  }

  Widget _segment(BuildContext context, (String, String, bool) item) {
    final (id, label, isIn) = item;
    final on = id == value;
    final tone = neutral ? context.hx.brand : (isIn ? context.hx.moneyIn : context.hx.moneyOut);
    return Semantics(
      button: true,
      selected: on,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: on ? context.hx.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: on ? [BoxShadow(color: context.hx.shadowFaint, blurRadius: 6, offset: const Offset(0, 2))] : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onChanged(id),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (on && !neutral) ...[
                        Icon(isIn ? Icons.south_west_rounded : Icons.north_east_rounded, size: 16, color: tone),
                        const SizedBox(width: 4),
                      ],
                      Text(label,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                            color: on ? tone : context.hx.inkMuted,
                          )),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
