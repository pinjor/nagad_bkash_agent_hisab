import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/ui/components.dart';
import '../../core/widgets/finder.dart';
import '../../core/widgets/hisab_icon.dart';
import 'khata_logic.dart';
import '../../core/theme/hisab_palette.dart';

/// খাতা দেখি: the finder, then one card per person (People.tsx `loan-list`).
class KhataList extends StatelessWidget {
  const KhataList({
    super.key,
    required this.anyone,
    required this.listed,
    required this.digits,
    required this.finding,
    required this.filterOn,
    required this.query,
    required this.onSearch,
    required this.onFilter,
    required this.onOpen,
    required this.onWrite,
  });

  /// Whether the khata has any person at all (for the empty text).
  final bool anyone;
  final List<KhataGroup> listed;
  final Digits digits;
  final bool finding, filterOn;
  final TextEditingController query;
  final VoidCallback onSearch, onFilter;
  final ValueChanged<String> onOpen;

  /// Opens নতুন লিখি (from the empty state).
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        FinderBar(
          finding: finding,
          filterOn: filterOn,
          onSearch: onSearch,
          onFilter: onFilter,
          filterKey: const Key('khata-filter'),
        ),
        if (finding)
          TextField(
            key: const Key('khata-search'),
            controller: query,
            autofocus: true,
            decoration: InputDecoration(hintText: tr('khata.039')),
          ),
        if (!anyone)
          HxEmpty(
            icon: 'users',
            title: tr('shell.012'),
            message: tr('khata.040'),
            action: FilledButton.icon(
              onPressed: onWrite,
              icon: HisabIcon('plus', size: 18, color: context.hx.onBrand),
              label: Text(tr('khata.041')),
            ),
          ),
        if (anyone && listed.isEmpty) HxEmpty(icon: 'search', title: tr('khata.042')),
        if (listed.isNotEmpty)
          HxGroup(children: [
            for (final g in listed) _PersonRow(group: g, digits: digits, onTap: () => onOpen(g.id)),
          ]),
      ],
    );
  }
}

/// One person: initial, name, `phone or ফোন নেই · brief`, a chevron.
class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.group, required this.digits, required this.onTap});
  final KhataGroup group;
  final Digits digits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phone = group.phone.isEmpty ? tr('khata.007') : group.phone;
    final initial = group.name.isEmpty ? '?' : String.fromCharCodes(group.name.runes.take(1));
    return HxRow(
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: context.hx.brandSoft,
        child: Text(initial, style: TextStyle(color: context.hx.brand, fontWeight: FontWeight.w700, fontSize: 16)),
      ),
      title: group.name,
      subtitle: '$phone · ${khataBrief(group, digits)}',
      chevron: true,
      onTap: onTap,
    );
  }
}
