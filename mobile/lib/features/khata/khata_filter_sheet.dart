import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/finder.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'khata_logic.dart';

/// ফিল্টার for the khata (People.tsx filter dialog). Every choice applies at once
/// through [onChanged]; দেখুন only closes.
class KhataFilterSheet extends StatefulWidget {
  const KhataFilterSheet({super.key, required this.initial, required this.onChanged});
  final KhataFilter initial;
  final ValueChanged<KhataFilter> onChanged;

  @override
  State<KhataFilterSheet> createState() => _KhataFilterSheetState();
}

class _KhataFilterSheetState extends State<KhataFilterSheet> {
  late KhataFilter _f = widget.initial;

  void _set(KhataFilter next) {
    setState(() => _f = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final spanSet = _f.from.isNotEmpty || _f.to.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        SheetHeader(title: tr('core.026')),
        FilterSection(
          tr('khata.025'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              ChoiceRow(
                items: [('all', tr('khata.026')), ('today', tr('khata.027')), ('7', tr('khata.028')), ('30', tr('khata.029'))],
                value: spanSet ? null : _f.when,
                onChanged: (id) => _set(_f.copyWith(when: id, from: '', to: '')),
              ),
              Row(
                children: [
                  Expanded(
                    child: DateBox(
                      key: const Key('filter-from'),
                      label: tr('khata.030'),
                      ymd: _f.from,
                      onChanged: (v) => _set(_f.copyWith(from: v)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DateBox(
                      key: const Key('filter-to'),
                      label: tr('khata.031'),
                      ymd: _f.to,
                      onChanged: (v) => _set(_f.copyWith(to: v)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        FilterSection(
          tr('core.031'),
          child: ChoiceRow(
            items: [('', tr('khata.026')), ('lend', tr('khata.032')), ('borrow', tr('khata.033'))],
            value: _f.way,
            onChanged: (id) => _set(_f.copyWith(way: id)),
          ),
        ),
        FilterSection(
          tr('khata.034'),
          child: ChoiceRow(
            items: [('', tr('khata.026')), ('open', tr('khata.035')), ('partial', tr('khata.036')), ('closed', tr('khata.037'))],
            value: _f.state,
            onChanged: (id) => _set(_f.copyWith(state: id)),
          ),
        ),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('khata.038'))),
        if (_f.on)
          OutlinedButton(
            onPressed: () => _set(_f.copyWith(way: '', state: '', when: 'all', from: '', to: '')),
            child: Text(tr('core.029')),
          ),
      ],
    );
  }
}
