import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/kind_toggle.dart';

const settingsSub = Hx.label;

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
      if (title != null)
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(title!, style: Hx.label.copyWith(fontWeight: FontWeight.w600, fontSize: 15)),
        ),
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

/// One settings row: a soft round icon, the title with an optional subtitle or body,
/// an optional trailing widget, a chevron when it opens something, and an optional
/// full-width part below (the digits switch). [danger] paints it red (লগ আউট).
class SettingTile extends StatelessWidget {
  const SettingTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.body,
    this.trailing,
    this.below,
    this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? body, trailing, below;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final tone = danger ? Hx.danger : Hx.ink;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: danger ? Hx.moneyOutSoft : Hx.surfaceSunk, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(icon, size: 21, color: danger ? Hx.danger : Hx.inkMuted),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(title, style: Hx.bodyStrong.copyWith(color: tone, fontWeight: FontWeight.w500, fontSize: 16.5)),
                    if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, style: Hx.caption),
                    ?body,
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 24, color: danger ? Hx.danger : Hx.inkSubtle),
              ],
            ],
          ),
          ?below,
        ],
      ),
    );
    return onTap == null ? content : InkWell(onTap: onTap, child: content);
  }
}

/// A small pill on a row (শীঘ্রই আসছে, a version number).
class TilePill extends StatelessWidget {
  const TilePill(this.text, {super.key, this.tone = Hx.brand, this.fill = Hx.brandSoft});
  final String text;
  final Color tone, fill;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(999)),
    child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tone)),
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
