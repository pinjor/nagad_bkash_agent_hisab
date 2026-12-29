import '../l10n/text.dart';
import 'package:flutter/material.dart';

import '../pockets.dart';
import '../widgets/hisab_icon.dart';
import '../widgets/pocket_mark.dart';
import 'tokens.dart';
import '../theme/hisab_palette.dart';

/// A titled block on the canvas: a small heading (with an optional trailing action)
/// above its content.
class HxSection extends StatelessWidget {
  const HxSection({super.key, this.title, this.trailing, required this.child, this.top = Hx.s6});
  final String? title;
  final Widget? trailing;
  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Hx.s1, 0, Hx.s1, Hx.s2),
              child: Row(children: [
                Expanded(child: Text(title!, style: context.hx.label.copyWith(fontWeight: FontWeight.w600))),
                ?trailing,
              ]),
            ),
          child,
        ]),
      );
}

/// A white rounded surface. Children are separated by hairlines when [divided].
class HxGroup extends StatelessWidget {
  const HxGroup({super.key, required this.children, this.divided = true, this.padding = EdgeInsets.zero});
  final List<Widget> children;
  final bool divided;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: context.hx.surface,
        borderRadius: Hx.surfaceRadius,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < children.length; i++) ...[
              if (divided && i > 0) const Divider(height: 1, thickness: 1, indent: Hx.s4, endIndent: Hx.s4),
              children[i],
            ],
          ]),
        ),
      );
}

/// One list row: leading mark, title and subtitle, trailing value, optional chevron.
class HxRow extends StatelessWidget {
  const HxRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.titleStyle,
  });
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Hx.s4, vertical: Hx.s3),
        child: Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: Hx.s3)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: titleStyle ?? context.hx.bodyStrong),
              if (subtitle != null && subtitle!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.hx.caption),
                ),
            ]),
          ),
          if (trailing != null) ...[
            const SizedBox(width: Hx.s3),
            Flexible(
              // Align fills the share so the value sits at the right edge, not mid-row.
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: trailing),
              ),
            ),
          ],
          if (chevron) ...[
            const SizedBox(width: Hx.s1),
            HisabIcon('chevron-right', size: 18, color: context.hx.inkSubtle),
          ],
        ]),
      ),
    );
    return onTap == null ? body : InkWell(onTap: onTap, child: body);
  }
}

/// A segmented control: a sunk track with the chosen option raised in white. An
/// option may carry a money tone that colours its label when chosen.
class HxSegmented<T> extends StatelessWidget {
  const HxSegmented({super.key, required this.options, required this.value, required this.onChanged});
  final List<(T, String, MoneyKind)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: context.hx.surfaceSunk, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          for (final (id, label, tone) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: id == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    constraints: const BoxConstraints(minHeight: 42),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: Hx.s2),
                    decoration: BoxDecoration(
                      color: id == value ? context.hx.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: id == value
                          ? [BoxShadow(color: context.hx.shadowSoft, blurRadius: 6, offset: const Offset(0, 1))]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: id == value ? FontWeight.w700 : FontWeight.w500,
                          color: id == value
                              ? (tone == MoneyKind.neutral ? context.hx.ink : context.hx.money(tone))
                              : context.hx.inkMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// A pocket's logo in a soft circle tinted with the pocket colour, so every pocket
/// reads at the same weight.
class PocketAvatar extends StatelessWidget {
  const PocketAvatar({super.key, required this.pocketId, this.size = 40});
  final String pocketId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = pocketById(pocketId);
    final tone = p.color == 'mobile' ? context.hx.mobileInk : context.hx.pocket(p.color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: Color.lerp(context.hx.surface, tone, .12), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: PocketMark(pocketId: pocketId, size: size * .6, color: tone),
    );
  }
}

/// A round icon badge in a soft tone (loans, staff, settings rows).
class HxBadge extends StatelessWidget {
  const HxBadge({super.key, required this.icon, this.tone = MoneyKind.neutral, this.size = 40, this.color});
  final String icon;
  final MoneyKind tone;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color == null ? context.hx.moneySoft(tone) : Color.lerp(context.hx.surface, color, .12),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: HisabIcon(icon, size: size * .5, color: color ?? (tone == MoneyKind.neutral ? context.hx.brand : context.hx.money(tone))),
      );
}

/// An empty state: icon, title, a line of help, and an optional action.
class HxEmpty extends StatelessWidget {
  const HxEmpty({super.key, required this.icon, required this.title, this.message, this.action});
  final String icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Hx.s8, horizontal: Hx.s6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          HxBadge(icon: icon, size: 56),
          const SizedBox(height: Hx.s3),
          Text(title, textAlign: TextAlign.center, style: context.hx.heading),
          if (message != null) ...[
            const SizedBox(height: Hx.s1),
            Text(message!, textAlign: TextAlign.center, style: context.hx.label),
          ],
          if (action != null) ...[const SizedBox(height: Hx.s4), action!],
        ]),
      );
}

/// A bar pinned to the bottom of a page that rides above the keyboard.
class HxActionBar extends StatelessWidget {
  const HxActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: context.hx.surface,
          border: Border(top: BorderSide(color: context.hx.line)),
        ),
        child: Padding(padding: const EdgeInsets.fromLTRB(Hx.s4, Hx.s3, Hx.s4, Hx.s3), child: child),
      );
}

/// One line of a confirm sheet: label left, value right.
class ConfirmLine {
  const ConfirmLine(this.label, this.value, {this.pocketId});
  final String label;
  final String value;

  /// Shows the pocket's mark before the value.
  final String? pocketId;
}

/// The confirm sheet (owner decision, ADR-0012): the amount, the lines, and [confirm].
/// Resolves true when the user confirms.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String amount,
  MoneyKind tone = MoneyKind.neutral,
  required List<ConfirmLine> lines,
  String? confirm,
  Key? confirmKey,
}) async {
  // Drop the keyboard first: otherwise closing the sheet hands focus back to the
  // last field and the keyboard pops up again over the form.
  FocusManager.instance.primaryFocus?.unfocus();
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.hx.surface,
    barrierColor: context.hx.scrim,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => SingleChildScrollView(
      key: const Key('confirm-sheet'),
      padding: const EdgeInsets.fromLTRB(Hx.s5, Hx.s2, Hx.s5, Hx.s5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: Hx.s4),
            decoration: BoxDecoration(color: context.hx.line, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        Text(title, textAlign: TextAlign.center, style: context.hx.label),
        const SizedBox(height: Hx.s1),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(amount, style: context.hx.display.copyWith(color: tone == MoneyKind.neutral ? context.hx.brand : context.hx.money(tone))),
        ),
        const SizedBox(height: Hx.s4),
        Container(
          decoration: BoxDecoration(color: context.hx.canvas, borderRadius: Hx.surfaceRadius),
          padding: const EdgeInsets.symmetric(horizontal: Hx.s4, vertical: Hx.s1),
          child: Column(children: [
            for (var i = 0; i < lines.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Hx.s3),
                child: Row(children: [
                  Expanded(flex: 2, child: Text(lines[i].label, style: context.hx.label)),
                  const SizedBox(width: Hx.s3),
                  // Values line up on the right edge.
                  Expanded(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (lines[i].pocketId != null) ...[
                          PocketMark(pocketId: lines[i].pocketId!, size: 20),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(lines[i].value,
                              textAlign: TextAlign.right,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                              style: context.hx.bodyStrong),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ],
          ]),
        ),
        const SizedBox(height: Hx.s5),
        FilledButton(
          key: confirmKey,
          // A second tap while the sheet closes must not pop the page below.
          onPressed: () {
            if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop(true);
          },
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: Text(confirm ?? tr('core.021')),
        ),
        const SizedBox(height: Hx.s2),
        TextButton(
          onPressed: () {
            if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop(false);
          },
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44), foregroundColor: context.hx.inkMuted),
          child: Text(tr('core.022')),
        ),
      ]),
    ),
  );
  return ok ?? false;
}
