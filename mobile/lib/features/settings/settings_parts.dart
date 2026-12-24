import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/kind_toggle.dart';

const settingsSub = Hx.label;
const _font = TextStyle(fontFamily: 'NotoSansBengali', fontFamilyFallback: ['HindSiliguri']);

/// A settings section: an optional heading over one white surface of rows.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      if (title != null) Padding(padding: const EdgeInsets.only(left: 4), child: Text(title!, style: Hx.heading)),
      Material(
        color: Hx.surface,
        borderRadius: Hx.surfaceRadius,
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 64),
            children[i],
          ],
        ]),
      ),
    ],
  );
}

/// One settings row: icon badge, title with an optional body line, an optional
/// trailing button, and an optional full-width part below (the digits switch).
class SettingItem extends StatelessWidget {
  const SettingItem({super.key, required this.icon, required this.title, this.body, this.trailing, this.below, this.danger = false});
  final String icon, title;
  final Widget? body, trailing, below;
  final bool danger;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          children: [
            HxBadge(icon: icon, size: 38, color: danger ? Hx.danger : null),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [Text(title, style: Hx.bodyStrong.copyWith(color: danger ? Hx.danger : null)), ?body],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
        ?below,
      ],
    ),
  );
}

class EditButton extends StatelessWidget {
  const EditButton({super.key, required this.editing, required this.onTap});
  final bool editing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton.outlined(
    onPressed: onTap,
    style: IconButton.styleFrom(
      side: const BorderSide(color: HisabColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: HisabIcon(editing ? 'check' : 'pencil', size: 18, color: HisabColors.foreground),
  );
}

class SmallOutlined extends StatelessWidget {
  const SmallOutlined({super.key, required this.label, required this.onTap, this.danger = false});
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      foregroundColor: danger ? Hx.danger : HisabColors.foreground,
      side: BorderSide(color: danger ? const Color(0x66C0262D) : HisabColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: _font.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    onPressed: onTap,
    child: Text(label),
  );
}

/// বাংলা / English, as a segmented control.
class DigitsSwitch extends StatelessWidget {
  const DigitsSwitch({super.key, required this.value, required this.onChanged});
  final Digits value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => KindToggle(
    items: const [('bn', 'বাংলা', true), ('en', 'English', true)],
    value: value == Digits.en ? 'en' : 'bn',
    onChanged: onChanged,
    neutral: true,
  );
}
