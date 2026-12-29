import 'package:flutter/material.dart';

import '../l10n/formats.dart';
import '../l10n/text.dart';
import '../pockets.dart';
import 'components.dart';
import 'tokens.dart';
import '../theme/hisab_palette.dart';

/// Pick one pocket: a four-column grid of tiles (logo and name). The chosen tile gets
/// a brand outline, a soft fill and a check.
class PocketPicker extends StatelessWidget {
  const PocketPicker({super.key, required this.value, required this.onChanged, this.pockets});
  final String value;
  final ValueChanged<String> onChanged;

  /// Defaults to all seven pockets.
  final List<Pocket>? pockets;

  @override
  Widget build(BuildContext context) {
    final list = pockets ?? seedPockets;
    return LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth < 300 ? 3 : 4;
      final w = (box.maxWidth - (cols - 1) * Hx.s2) / cols;
      return Wrap(spacing: Hx.s2, runSpacing: Hx.s2, children: [
        for (final p in list) SizedBox(width: w, child: _Tile(pocket: p, on: p.id == value, onTap: () => onChanged(p.id))),
      ]);
    });
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.pocket, required this.on, required this.onTap});
  final Pocket pocket;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: Hx.controlRadius,
      side: BorderSide(color: on ? context.hx.brand : context.hx.line, width: on ? 2 : 1),
    );
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        key: Key('pocket-tile-${pocket.id}'),
        color: on ? context.hx.brandSoft : context.hx.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Stack(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                PocketAvatar(pocketId: pocket.id, size: 38),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(pocketName(currentLang, pocket.id, pocket.nameBn),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                        color: on ? context.hx.brand : context.hx.ink,
                      )),
                ),
              ]),
            ),
            if (on)
              Positioned(
                top: 4,
                right: 4,
                child: CircleAvatar(
                  radius: 8,
                  backgroundColor: context.hx.brand,
                  child: Icon(Icons.check_rounded, size: 12, color: context.hx.onBrand),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
