import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/kind_toggle.dart';
import 'add_staff_sheet.dart' show StaffField;
import '../../core/theme/hisab_palette.dart';

/// ভূমিকা: কর্মচারী or অ্যাডমিন (ADR-0022, web RolePick.tsx). Shown to the owner only.
class RolePick extends StatelessWidget {
  const RolePick({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => StaffField(
    label: tr('staff.017'),
    child: KindToggle(
      items: [('employee', tr('shell.027'), true), ('admin', tr('settings.093'), true)],
      value: value,
      onChanged: onChanged,
      neutral: true,
    ),
  );
}

/// The অ্যাডমিন tag on a staff card and page.
class AdminTag extends StatelessWidget {
  const AdminTag({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: context.hx.brandSoft, borderRadius: BorderRadius.circular(999)),
    child: Text(tr('settings.093'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.hx.primary)),
  );
}
