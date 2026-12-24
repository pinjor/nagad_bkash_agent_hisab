import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_icon.dart';

const settingsSub = TextStyle(fontSize: 15, color: HisabColors.mutedForeground);
const _font = TextStyle(fontFamily: 'NotoSansBengali', fontFamilyFallback: ['HindSiliguri']);

/// `.settings-group`: an optional heading over its rows.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      if (title != null) Text(title!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ...children,
    ],
  );
}

/// `.settings-list article`: icon, title with an optional body line, an optional
/// trailing button, and an optional full-width part below (the digits switch).
class SettingItem extends StatelessWidget {
  const SettingItem({super.key, required this.icon, required this.title, this.body, this.trailing, this.below});
  final String icon, title;
  final Widget? body, trailing, below;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: HisabColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: HisabColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HisabIcon(icon, size: 24, color: HisabColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)), ?body],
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
  const SmallOutlined({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      foregroundColor: HisabColors.foreground,
      side: const BorderSide(color: HisabColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: _font.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    onPressed: onTap,
    child: Text(label),
  );
}

/// `.segmented`: বাংলা / English.
class DigitsSwitch extends StatelessWidget {
  const DigitsSwitch({super.key, required this.value, required this.onChanged});
  final Digits value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget half(String id, String label, bool on) => Expanded(
      child: Semantics(
        selected: on,
        child: on
            ? FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  textStyle: _font.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                onPressed: () => onChanged(id),
                child: Text(label),
              )
            : TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: HisabColors.foreground,
                  textStyle: _font.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
                ),
                onPressed: () => onChanged(id),
                child: Text(label),
              ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(border: Border.all(color: HisabColors.border), borderRadius: BorderRadius.circular(10)),
      child: Row(children: [half('bn', 'বাংলা', value == Digits.bn), half('en', 'English', value == Digits.en)]),
    );
  }
}
