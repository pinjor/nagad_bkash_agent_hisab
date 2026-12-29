import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/hisab_palette.dart';

/// One of the web's lucide icons (exported by scripts/export-ui-icons.mjs), tinted
/// like an [Icon]: [color], else the ambient [IconTheme] colour.
class HisabIcon extends StatelessWidget {
  const HisabIcon(this.name, {super.key, this.size = 20, this.color});

  /// The kebab-case lucide name, e.g. `hand-coins`.
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? IconTheme.of(context).color ?? context.hx.ink;
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
