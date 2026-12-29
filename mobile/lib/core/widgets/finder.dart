import '../l10n/text.dart';
import 'package:flutter/material.dart';

import '../dates.dart';
import 'hisab_icon.dart';
import '../theme/hisab_palette.dart';

/// The web's `.finder-actions`: খুঁজুন (toggles a search field) and ফিল্টার (opens the
/// filter sheet; highlighted while a filter is on).
class FinderBar extends StatelessWidget {
  const FinderBar({
    super.key,
    required this.finding,
    required this.filterOn,
    required this.onSearch,
    required this.onFilter,
    this.filterKey,
  });

  final bool finding, filterOn;
  final VoidCallback onSearch, onFilter;
  final Key? filterKey;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.end,
    spacing: 8,
    runSpacing: 8,
    children: [
      _FinderButton(icon: 'search', label: tr('core.025'), on: finding, onTap: onSearch),
      _FinderButton(key: filterKey, icon: 'sliders-horizontal', label: tr('core.026'), on: filterOn, onTap: onFilter),
    ],
  );
}

class _FinderButton extends StatelessWidget {
  const _FinderButton({super.key, required this.icon, required this.label, required this.on, required this.onTap});
  final String icon, label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colour = on ? context.hx.primary : context.hx.foreground;
    return Semantics(
      selected: on,
      button: true,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: colour,
          backgroundColor: context.hx.card,
          side: BorderSide(color: on ? context.hx.primary : context.hx.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          // A button's textStyle replaces the theme font, so name it again.
          textStyle: const TextStyle(
            fontFamily: 'NotoSansBengali',
            fontFamilyFallback: ['HindSiliguri'],
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: onTap,
        icon: HisabIcon(icon, size: 18, color: colour),
        label: Text(label),
      ),
    );
  }
}

/// A labelled group in a filter sheet (`.report-filters > div > span`).
class FilterSection extends StatelessWidget {
  const FilterSection(this.label, {super.key, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.hx.mutedForeground),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

/// `.filter-row`: chips, the chosen one filled. [value] null = none chosen.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({super.key, required this.items, required this.value, required this.onChanged, this.leading});
  final List<(String, String)> items;
  final String? value;
  final ValueChanged<String> onChanged;

  /// An optional mark before a chip's label (the pocket chips' PocketMark).
  final Widget? Function(String id)? leading;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (id, label) in items)
        Semantics(
          selected: id == value,
          button: true,
          child: Material(
            color: id == value ? context.hx.primary : context.hx.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: id == value ? context.hx.primary : context.hx.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onChanged(id),
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  widthFactor: 1,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      ?leading?.call(id),
                      Flexible(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 15,
                            color: id == value ? context.hx.primaryForeground : context.hx.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Opens the date picker on [current] (or today) and returns `YYYY-MM-DD`, or null.
Future<String?> pickYmd(BuildContext context, String current) async {
  final picked = await showDatePicker(
    context: context,
    initialDate: current.length == 10 ? DateTime.parse(current) : DateTime.now(),
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
  );
  if (picked == null) return null;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${picked.year}-${two(picked.month)}-${two(picked.day)}';
}

/// A labelled date input (`<label>শুরু<input type="date"></label>`): tap to pick, ✕ to clear.
class DateBox extends StatelessWidget {
  const DateBox({super.key, required this.label, required this.ymd, required this.onChanged});
  final String label, ymd;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Material(
        color: context.hx.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: context.hx.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () async {
            final picked = await pickYmd(context, ymd);
            if (picked != null) onChanged(picked);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    dateInputText(ymd),
                    style: TextStyle(
                      fontSize: 15,
                      color: ymd.isEmpty ? context.hx.mutedForeground : context.hx.foreground,
                    ),
                  ),
                ),
                if (ymd.isNotEmpty)
                  IconButton(
                    tooltip: tr('core.027'),
                    onPressed: () => onChanged(''),
                    icon: HisabIcon('x', size: 16, color: context.hx.mutedForeground),
                  )
                else
                  const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.calendar_today_outlined, size: 18)),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
