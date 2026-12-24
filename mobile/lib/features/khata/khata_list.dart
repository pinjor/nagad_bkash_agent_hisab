import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/finder.dart';
import '../../core/widgets/hisab_icon.dart';
import 'khata_logic.dart';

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
  });

  /// Whether the khata has any person at all (for the empty text).
  final bool anyone;
  final List<KhataGroup> listed;
  final Digits digits;
  final bool finding, filterOn;
  final TextEditingController query;
  final VoidCallback onSearch, onFilter;
  final ValueChanged<String> onOpen;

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
            decoration: const InputDecoration(hintText: 'নাম, ফোন, টাকা'),
          ),
        if (!anyone) const _Empty('এখনো কেউ নেই। নতুন লিখি খুলে নতুন নাম যোগ করুন।'),
        if (anyone && listed.isEmpty) const _Empty('কিছু মেলেনি।'),
        for (final g in listed) _PersonCard(group: g, digits: digits, onTap: () => onOpen(g.id)),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 16, color: HisabColors.mutedForeground),
    ),
  );
}

/// `.khata-person-card`: the name, `phone or ফোন নেই · brief`, a chevron.
class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.group, required this.digits, required this.onTap});
  final KhataGroup group;
  final Digits digits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phone = group.phone.isEmpty ? 'ফোন নেই' : group.phone;
    return Material(
      color: HisabColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: HisabColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(group.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3)),
                    Text(
                      '$phone · ${khataBrief(group, digits)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: HisabColors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const HisabIcon('chevron-right', size: 20, color: HisabColors.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }
}
