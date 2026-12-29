import '../../core/l10n/formats.dart';
import '../../core/l10n/pocket_label.dart';
import '../../core/l10n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/owner_edit.dart';
import '../../core/providers.dart';
import '../../core/ui/components.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'entry_edit_sheet.dart';
import 'report_cards.dart';
import '../../core/theme/hisab_palette.dart';

/// Entries the owner may change from রিপোর্ট; loans are changed in খাতা.
const editableTypes = {'CASH_IN', 'CASH_OUT', 'FLEXI'};
const loanTypes = {'LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT'};

String _pocket(Object? id) => pocketLabel(id) ?? '—';

/// One history row, as the web's `historyText`:
/// `এডিট: টাকা ৳ ৪০০ → ৳ ৫০০, পকেট হাতে নগদ → বিকাশ · মালিক · ২৭ ডিসেম্বর এ ১০:৩০ AM`.
String historyText(EditRecord r, Digits digits) {
  final who = tr('khata.080', {'p': r.actor.isEmpty ? tr('reports.062') : r.actor, 'p2': formatDate(currentLang, r.at, DateStyle.longStamp)});
  if (r.action == 'void') return tr('reports.006', {'who': who});
  final was = r.before, now = r.after;
  String text(Object? v) => '${v ?? ''}'.isEmpty ? '—' : '$v';
  final parts = [
    if (was['amount_paisa'] != now['amount_paisa'])
      tr('reports.007', {'p': taka(asInt(was['amount_paisa']), digits), 'p2': taka(asInt(now['amount_paisa']), digits)}),
    if (was['pocket_id'] != now['pocket_id']) tr('reports.008', {'p': _pocket(was['pocket_id']), 'p2': _pocket(now['pocket_id'])}),
    if ('${was['phone'] ?? ''}' != '${now['phone'] ?? ''}') tr('reports.009', {'p': text(was['phone']), 'p2': text(now['phone'])}),
    if ('${was['party'] ?? ''}' != '${now['party'] ?? ''}') tr('reports.010', {'p': text(was['party']), 'p2': text(now['party'])}),
  ];
  return tr('reports.011', {'p': parts.isEmpty ? tr('reports.063') : parts.join(', '), 'who': who});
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
      _note = tr('khata.057');
    });
    _changed();
  }

  Future<void> _void() async {
    setState(() { _error = ''; _note = ''; });
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('reports.012')),
        content: Text(tr('reports.013')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('shell.043'))),
          TextButton(
            key: const Key('line-void-confirm'),
            style: TextButton.styleFrom(foregroundColor: context.hx.destructive),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr('shell.042')),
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
    final done = TextStyle(fontWeight: FontWeight.w700, color: context.hx.mutedForeground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        SheetHeader(title: tr('reports.014')),
        HxGroup(children: [HisabRow(line: _line, digits: digits)]),
        if (!active) Text(tr('khata.058'), textAlign: TextAlign.center, style: done),
        if (active && _note.isNotEmpty) Text(_note, textAlign: TextAlign.center, style: done),
        if (active && loanTypes.contains(_line.txnType)) Text(tr('reports.015'), textAlign: TextAlign.center),
        if (active && editableTypes.contains(_line.txnType))
          Row(spacing: 10, children: [
            Expanded(child: OutlinedButton.icon(
              key: const Key('line-edit'),
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
              label: Text(tr('khata.052')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            )),
            Expanded(child: OutlinedButton.icon(
              key: const Key('line-void'),
              onPressed: _busy ? null : _void,
              icon: const Icon(Icons.delete_outline),
              label: Text(tr('shell.042')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: context.hx.destructive),
            )),
          ]),
        FormError(_error),
        if (_history.isNotEmpty) ...[
          Text(tr('reports.016'), style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final r in _history) Text(historyText(r, digits), style: const TextStyle(fontSize: 14)),
        ],
      ],
    );
  }
}
