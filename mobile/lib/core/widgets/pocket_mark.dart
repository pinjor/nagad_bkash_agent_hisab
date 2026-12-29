import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/hisab_palette.dart';

/// The pocket's mark, as the web's PocketMark.tsx: real bKash / Nagad / Rocket logos,
/// line icons for the rest (tinted with the current icon colour). Unknown ids get cash.
/// Brand logos are fitted into the same box so they read at the same weight (KI-13).
class PocketMark extends StatelessWidget {
  const PocketMark({super.key, required this.pocketId, this.size = 28, this.color});
  final String pocketId;
  final double size;

  /// Tint for line icons; defaults to the surrounding IconTheme colour.
  final Color? color;

  static const _brands = {'BKASH': 'bkash', 'NAGAD': 'nagad', 'ROCKET': 'rocket'};
  static const _lines = {'FLEXI': 'flexi', 'PHARMA': 'pharma', 'MOBILE': 'mobile'};

  /// The asset file used for [pocketId].
  static String assetFor(String pocketId) =>
      'assets/pockets/${_brands[pocketId] ?? _lines[pocketId] ?? 'cash'}.svg';

  @override
  Widget build(BuildContext context) {
    final brand = _brands.containsKey(pocketId);
    final tint = color ?? IconTheme.of(context).color ?? context.hx.ink;
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: SvgPicture.asset(
          assetFor(pocketId),
          width: brand ? size : size * 0.72,
          height: brand ? size : size * 0.72,
          fit: BoxFit.contain,
          colorFilter: brand ? null : ColorFilter.mode(tint, BlendMode.srcIn),
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
