import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/send_card.dart' show phoneDigitsFormatter;
import '../../core/theme/hisab_palette.dart';

const profileFont = TextStyle(fontFamily: 'NotoSansBengali', fontFamilyFallback: ['HindSiliguri']);
/// Profile card values (phone, PIN).
TextStyle profileValue(BuildContext context) =>
    TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.hx.profileStrong);

/// `.profile-head`: the green band with the avatar, the name and its edit button.
class ProfileHead extends StatelessWidget {
  const ProfileHead({super.key, required this.editing, required this.name, required this.field, required this.onEdit});
  final bool editing;
  final String name;
  final TextEditingController field;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 120),
    padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
    decoration: BoxDecoration(
      color: context.hx.bannerFill, // solid brand; no gradients (ADR-0012); a deep green in dark
    ),
    child: Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: context.hx.profileMarkBg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: HisabIcon('user', size: 32, color: context.hx.profileMarkInk),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: editing
              ? InlineField(fieldKey: const Key('profile-name'), controller: field)
              : Text(
                  name.isEmpty ? tr('khata.002') : name,
                  style: TextStyle(color: context.hx.onInk, fontSize: 26, fontWeight: FontWeight.w700, height: 1.15),
                ),
        ),
        if (onEdit != null) ...[
          const SizedBox(width: 8),
          MiniIconButton(
            icon: editing ? 'check' : 'pencil',
            tip: editing ? tr('settings.025') : tr('settings.026'),
            onTap: onEdit!,
            light: true,
          ),
        ],
      ],
    ),
  );
}

/// `.profile-sub`: a tinted tile with an icon, a label, an optional action and its body.
class ProfileTile extends StatelessWidget {
  const ProfileTile({super.key, required this.colour, required this.icon, required this.label, required this.children, this.action});
  final Color colour;
  final String icon, label;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: context.hx.profileIcoBg, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: HisabIcon(icon, size: 18, color: context.hx.profileInk),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.hx.profileInk)),
              ),
            ),
            if (action != null) ...[const SizedBox(width: 4), action!],
          ],
        ),
        ...children,
      ],
    ),
  );
}

class MiniIconButton extends StatelessWidget {
  const MiniIconButton({super.key, required this.icon, required this.tip, required this.onTap, this.light = false});
  final String icon, tip;
  final VoidCallback onTap;
  final bool light;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tip,
    onPressed: onTap,
    style: IconButton.styleFrom(
      minimumSize: const Size(36, 36),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      fixedSize: const Size(36, 36),
      padding: EdgeInsets.zero,
      backgroundColor: light ? Colors.transparent : context.hx.profileEditBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(light ? 12 : 10),
        side: BorderSide(color: light ? context.hx.onInk : context.hx.profileEditLine, width: light ? 1.5 : 1),
      ),
    ),
    icon: HisabIcon(icon, size: 16, color: light ? context.hx.onInk : context.hx.profileInk),
  );
}

class InlineField extends StatelessWidget {
  const InlineField({super.key, required this.fieldKey, required this.controller, this.phone = false});
  final Key fieldKey;
  final TextEditingController controller;
  final bool phone;

  @override
  Widget build(BuildContext context) => TextField(
    key: fieldKey,
    controller: controller,
    autofocus: true,
    maxLength: phone ? 11 : 60,
    keyboardType: phone ? TextInputType.phone : TextInputType.name,
    inputFormatters: phone ? const [phoneDigitsFormatter] : null,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    decoration: InputDecoration(
      counterText: '',
      isDense: true,
      filled: true,
      fillColor: context.hx.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
    ),
  );
}
