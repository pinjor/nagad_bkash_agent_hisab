import 'package:flutter/material.dart';

import '../../core/pockets.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/finder.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/pocket_mark.dart';
import 'report_logic.dart';

/// ফিল্টার for the reports (Reports.tsx filter dialog). Every choice applies at once
/// through [onChanged]; দেখুন only closes.
class ReportFilterSheet extends StatefulWidget {
  const ReportFilterSheet({super.key, required this.initial, required this.onChanged});
  final ReportFilter initial;
  final ValueChanged<ReportFilter> onChanged;

  @override
  State<ReportFilterSheet> createState() => _ReportFilterSheetState();
}

class _ReportFilterSheetState extends State<ReportFilterSheet> {
  late ReportFilter _f = widget.initial;

  void _set(ReportFilter next) {
    setState(() => _f = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final datesSet = _f.from.isNotEmpty || _f.to.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        const SheetHeader(title: 'ফিল্টার'),
        const Text(
          'সময়, ধরন, আর পকেট বেছে নিন। তারপর দেখুন চাপুন।',
          style: TextStyle(fontSize: 15, color: HisabColors.mutedForeground),
        ),
        FilterSection(
          'সময়',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              ChoiceRow(
                items: reportRanges,
                value: datesSet ? null : _f.range,
                onChanged: (id) => _set(_f.copyWith(range: id, from: '', to: '')),
              ),
              Row(
                children: [
                  Expanded(
                    child: DateBox(
                      key: const Key('report-from'),
                      label: 'শুরু',
                      ymd: _f.from,
                      onChanged: (v) => _set(_f.copyWith(from: v, range: 'custom')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DateBox(
                      key: const Key('report-to'),
                      label: 'শেষ',
                      ymd: _f.to,
                      onChanged: (v) => _set(_f.copyWith(to: v, range: 'custom')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        FilterSection(
          'ধরন',
          child: ChoiceRow(items: reportKinds, value: _f.kind, onChanged: (id) => _set(_f.copyWith(kind: id))),
        ),
        FilterSection(
          'পকেট',
          child: ChoiceRow(
            items: [('', 'সব পকেট'), for (final p in seedPockets) (p.id, p.nameBn)],
            value: _f.pocket,
            leading: (id) => id.isEmpty ? null : PocketMark(pocketId: id, size: 20),
            onChanged: (id) => _set(_f.copyWith(pocket: id)),
          ),
        ),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('দেখুন')),
        if (_f.on)
          OutlinedButton(
            onPressed: () => _set(_f.copyWith(range: reportDefaultRange, kind: '', pocket: '', from: '', to: '')),
            child: const Text('সব মুছুন'),
          ),
      ],
    );
  }
}
