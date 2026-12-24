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
        const SheetHeader(title: 'ফিল্টার'),
        FilterSection(
          'সময়',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              ChoiceRow(
                items: const [('all', 'সব'), ('today', 'আজ'), ('7', '৭ দিন'), ('30', '৩০ দিন')],
                value: spanSet ? null : _f.when,
                onChanged: (id) => _set(_f.copyWith(when: id, from: '', to: '')),
              ),
              Row(
                children: [
                  Expanded(
                    child: DateBox(
                      key: const Key('filter-from'),
                      label: 'শুরু',
                      ymd: _f.from,
                      onChanged: (v) => _set(_f.copyWith(from: v)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DateBox(
                      key: const Key('filter-to'),
                      label: 'শেষ',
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
          'ধরন',
          child: ChoiceRow(
            items: const [('', 'সব'), ('lend', 'আমি দিয়েছি'), ('borrow', 'আমি নিয়েছি')],
            value: _f.way,
            onChanged: (id) => _set(_f.copyWith(way: id)),
          ),
        ),
        FilterSection(
          'অবস্থা',
          child: ChoiceRow(
            items: const [('', 'সব'), ('open', 'এখনো খোলা'), ('partial', 'কিছু ফিরেছে'), ('closed', 'শোধ হয়ে গেছে')],
            value: _f.state,
            onChanged: (id) => _set(_f.copyWith(state: id)),
          ),
        ),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('দেখুন')),
        if (_f.on)
          OutlinedButton(
            onPressed: () => _set(_f.copyWith(way: '', state: '', when: 'all', from: '', to: '')),
            child: const Text('সব মুছুন'),
          ),
      ],
    );
  }
}
