import 'package:flutter/material.dart';

import '../theme/hisab_colors.dart';
import '../theme/hisab_theme.dart';

/// The web's `.send-kinds` pair: a green "in" pill and a red "out" pill, the chosen
/// one filled. Each item is `(id, label, isIn)`.
class KindToggle extends StatelessWidget {
  const KindToggle({super.key, required this.items, required this.value, required this.onChanged});

  final List<(String, String, bool)> items;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ধরন',
      container: true,
      child: Row(children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _pill(items[i])),
        ],
      ]),
    );
  }

  Widget _pill((String, String, bool) item) {
    final (id, label, isIn) = item;
    final on = id == value;
    final tone = isIn ? HisabColors.cash : moneyTook;
    final tint = Color.lerp(Colors.white, tone, isIn ? .16 : .14)!;
    final edge = Color.lerp(Colors.white, tone, isIn ? .45 : .40)!;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? tone : tint,
        shape: StadiumBorder(side: BorderSide(color: on ? tone : edge)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => onChanged(id),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: on ? Colors.white : tone)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
