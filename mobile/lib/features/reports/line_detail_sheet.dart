import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/owner_edit.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/ui/components.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'entry_edit_sheet.dart';
import 'report_cards.dart';

/// Entries the owner may change from রিপোর্ট; loans are changed in খাতা.
const editableTypes = {'CASH_IN', 'CASH_OUT', 'FLEXI'};
const loanTypes = {'LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT'};

String _pocket(Object? id) => seedPockets.where((p) => p.id == id).firstOrNull?.nameBn ?? '—';

/// One history row, as the web's `historyText`:
/// `এডিট: টাকা ৳ ৪০০ → ৳ ৫০০, পকেট হাতে নগদ → বিকাশ · মালিক · ২৭ ডিসে, ১০:৩০ AM`.
String historyText(EditRecord r, Digits digits) {
  final who = '${r.actor.isEmpty ? 'কে বদলেছে জানা নেই' : r.actor} · ${bnStamp(r.at)}';
  if (r.action == 'void') return 'বাতিল · $who';
  final was = r.before, now = r.after;
  String text(Object? v) => '${v ?? ''}'.isEmpty ? '—' : '$v';
  final parts = [
    if (was['amount_paisa'] != now['amount_paisa'])
      'টাকা ${taka(asInt(was['amount_paisa']), digits)} → ${taka(asInt(now['amount_paisa']), digits)}',
    if (was['pocket_id'] != now['pocket_id']) 'পকেট ${_pocket(was['pocket_id'])} → ${_pocket(now['pocket_id'])}',
    if ('${was['phone'] ?? ''}' != '${now['phone'] ?? ''}') 'ফোন ${text(was['phone'])} → ${text(now['phone'])}',
    if ('${was['party'] ?? ''}' != '${now['party'] ?? ''}') 'নাম ${text(was['party'])} → ${text(now['party'])}',
  ];
  return 'এডিট: ${parts.isEmpty ? 'কিছু বদলায়নি' : parts.join(', ')} · $who';
}

/// A রিপোর্ট line opened by the owner (ADR-0017): এডিট and মুছুন (বাতিল) for entries,
/// `খাতা থেকে বদলান` for loan lines, and the change history. [onChanged] reloads রিপোর্ট.
class LineDetailSheet extends ConsumerStatefulWidget {
  const LineDetailSheet({super.key, required this.line, required this.onChanged});
  final ReportLine line;
  final VoidCallback onChanged;

  @override
  ConsumerState<LineDetailSheet> createState() => _LineDetailSheetState();
}

class _LineDetailSheetState extends ConsumerState<LineDetailSheet> {
  late ReportLine _line = widget.line;
  List<EditRecord> _history = const [];
  String _error = '', _note = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadHistory());
  }

  Future<void> _loadHistory() async {
    try {
      final rows = await ref.read(hisabApiProvider).edits('transaction', widget.line.id);
      if (mounted) setState(() => _history = rows);
    } catch (_) {/* history is a nicety; the line still shows */}
  }

  void _changed() {
    widget.onChanged();
    unawaited(ref.read(hisabControllerProvider.notifier).syncNow());
    unawaited(_loadHistory());
  }

  Future<void> _edit() async {
    setState(() { _error = ''; _note = ''; });
    final done = await showHisabSheet<EntryChange>(context, builder: (_) => EntryEditSheet(line: _line));
    if (done == null || !mounted) return;
    setState(() {
      _line = _line.copyWith(amountPaisa: done.amountPaisa, pocketId: done.pocketId, phone: done.phone, party: done.party, edited: true);
      _note = 'বদলানো হয়েছে';
    });
    _changed();
  }

  Future<void> _void() async {
    setState(() { _error = ''; _note = ''; });
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('এই হিসাব বাতিল করবেন?'),
        content: const Text('টাকা পকেটে ফিরে যাবে। রিপোর্টে বাতিল লেখা থাকবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('থাক')),
          TextButton(
            key: const Key('line-void-confirm'),
            style: TextButton.styleFrom(foregroundColor: HisabColors.destructive),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('মুছুন'),
          ),
        ],
      ),
    );
    if (sure != true || _busy || !mounted) return;
    setState(() => _busy = true);
    try {
      final ready = await ownerReady(
        online: ref.read(hisabControllerProvider).online,
        syncNow: ref.read(hisabControllerProvider.notifier).syncNow,
        countPending: ref.read(localStoreProvider).countPending,
      );
      if (ready.isNotEmpty) {
        if (mounted) setState(() => _error = ready);
        return;
      }
      await ref.read(hisabApiProvider).voidTransaction(widget.line.id);
      if (!mounted) return;
      setState(() => _line = _line.copyWith(status: 'void'));
      _changed();
    } catch (cause) {
      if (mounted) setState(() => _error = ownerError(cause));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = ref.watch(hisabControllerProvider).digits;
    final active = !_line.isVoid;
    const done = TextStyle(fontWeight: FontWeight.w700, color: HisabColors.mutedForeground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        const SheetHeader(title: 'হিসাবের বিস্তারিত'),
        HxGroup(children: [HisabRow(line: _line, digits: digits)]),
        if (!active) const Text('বাতিল হয়েছে', textAlign: TextAlign.center, style: done),
        if (active && _note.isNotEmpty) Text(_note, textAlign: TextAlign.center, style: done),
        if (active && loanTypes.contains(_line.txnType)) const Text('খাতা থেকে বদলান', textAlign: TextAlign.center),
        if (active && editableTypes.contains(_line.txnType))
          Row(spacing: 10, children: [
            Expanded(child: OutlinedButton.icon(
              key: const Key('line-edit'),
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('এডিট'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            )),
            Expanded(child: OutlinedButton.icon(
              key: const Key('line-void'),
              onPressed: _busy ? null : _void,
              icon: const Icon(Icons.delete_outline),
              label: const Text('মুছুন'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: HisabColors.destructive),
            )),
          ]),
        FormError(_error),
        if (_history.isNotEmpty) ...[
          const Text('বদলের ইতিহাস', style: TextStyle(fontWeight: FontWeight.w700)),
          for (final r in _history) Text(historyText(r, digits), style: const TextStyle(fontSize: 14)),
        ],
      ],
    );
  }
}
