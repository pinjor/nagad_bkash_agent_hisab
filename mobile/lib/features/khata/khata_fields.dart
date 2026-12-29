import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/hisab_icon.dart';
import 'khata_data.dart';
import '../../core/theme/hisab_palette.dart';

/// `.khata-name-row`: the person dropdown (`নাম বেছে নিন`) and the নতুন নাম button.
class PersonPicker extends StatelessWidget {
  const PersonPicker({
    super.key,
    required this.people,
    required this.value,
    required this.onChanged,
    required this.onAdd,
  });

  final List<KhataPerson> people;
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final known = people.any((p) => p.id == value);
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: context.hx.surfaceSunk, // filled, like every input (ADR-0012)
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const Key('khata-person'),
                isExpanded: true,
                value: known ? value : null,
                hint: Text(tr('khata.022'), style: _picked(context)),
                icon: HisabIcon('chevron-down', size: 18, color: context.hx.mutedForeground),
                style: _picked(context),
                items: [
                  for (final p in people)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis, maxLines: 1),
                    ),
                ],
                onChanged: (id) => onChanged(id ?? ''),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onAdd,
          child: Text(tr('khata.023'), style: const TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}

TextStyle _picked(BuildContext context) => TextStyle(
  fontFamily: 'NotoSansBengali',
  fontFamilyFallback: ['HindSiliguri'],
  fontSize: 18,
  fontWeight: FontWeight.w700,
  color: context.hx.foreground,
);

/// `.khata-due`: কবে ফেরত আশা করেন, the date (tap to pick) and ✕ to clear it.
class DueDateRow extends StatelessWidget {
  const DueDateRow({
    super.key,
    required this.text,
    required this.hasValue,
    required this.onPick,
    required this.onClear,
  });

  final String text;
  final bool hasValue;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.hx.border)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(tr('khata.024'), style: bold)),
          InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    text,
                    style: bold.copyWith(color: hasValue ? context.hx.foreground : context.hx.mutedForeground),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.calendar_today_outlined, size: 20),
                ],
              ),
            ),
          ),
          if (hasValue)
            IconButton(
              tooltip: tr('core.027'),
              onPressed: onClear,
              icon: HisabIcon('x', size: 18, color: context.hx.mutedForeground),
            ),
        ],
      ),
    );
  }
}
