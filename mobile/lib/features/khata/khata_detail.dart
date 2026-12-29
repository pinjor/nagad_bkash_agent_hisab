import '../../core/l10n/formats.dart';
import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ledger/ledger_view.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/pocket_mark.dart';
import '../../core/widgets/taka_field.dart';
import 'khata_fact.dart';
import 'khata_logic.dart';
import 'khata_owner_actions.dart';
import '../../core/theme/hisab_palette.dart';

/// One person's page (People.tsx `khata-detail`): who, then each loan with its facts,
/// its history, and — for the owner — a repayment row.
class KhataDetail extends ConsumerStatefulWidget {
  const KhataDetail({
    super.key,
    required this.group,
    required this.isAdmin,
    required this.digits,
    required this.onRepaid,
    required this.onChanged,
    required this.onGone,
  });

  final KhataGroup group;
  final bool isAdmin;
  final Digits digits;

  /// After a repayment is queued: popup with [detail], sync, reload.
  final Future<void> Function(String detail) onRepaid;

  /// After an owner এডিট or বাতিল (ADR-0018): sync and reload.
  final Future<void> Function() onChanged;

  /// After the person is deleted: close the page.
  final VoidCallback onGone;

  @override
  ConsumerState<KhataDetail> createState() => _KhataDetailState();
}

class _KhataDetailState extends ConsumerState<KhataDetail> with KhataOwnerActions {
  final _repay = <String, TextEditingController>{};
  final _busy = <String>{};
  String _error = '', _note = '';

  @override
  void showOutcome({String note = '', String error = ''}) {
    if (mounted) setState(() { _note = note; _error = error; });
  }

  @override
  void dispose() {
    for (final c in _repay.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _field(String id) => _repay.putIfAbsent(id, TextEditingController.new);

  /// People.tsx `pay`.
  Future<void> _pay(LoanView loan) async {
    if (!widget.isAdmin || _busy.contains(loan.id)) return;
    _busy.add(loan.id);
    try {
      final paisa = toPaisa(_field(loan.id).text.isEmpty ? '0' : _field(loan.id).text);
      if (paisa == 0) return;
      await ref
          .read(localStoreProvider)
          .queueRepayment(loanId: loan.id, amountPaisa: paisa, pocketId: loan.pocketId, direction: loan.direction);
      if (!mounted) return;
      _field(loan.id).clear();
      setState(() => _error = '');
      await widget.onRepaid('${_backLabel(loan.direction)} · ${taka(paisa, widget.digits)}');
    } catch (_) {
      if (mounted) setState(() => _error = tr('khata.006'));
    } finally {
      _busy.remove(loan.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    final muted = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.hx.mutedForeground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(g.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.25)),
            Text(g.phone.isEmpty ? tr('khata.007') : g.phone, style: muted),
            Text(tr('khata.008', {'p': wrote(g.writer)}), style: muted),
          ],
        ),
        personTools(),
        if (_note.isNotEmpty) Text(_note, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.hx.mutedForeground)),
        if (_error.isNotEmpty) FormError(_error),
        if (g.loans.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              tr('khata.009'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: context.hx.mutedForeground),
            ),
          ),
        for (final loan in g.loans) _loanCard(loan),
      ],
    );
  }

  Widget _loanCard(LoanView loan) {
    final lend = loan.direction == 'lend';
    final tone = lend ? context.hx.owed : context.hx.held;
    final d = widget.digits;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.hx.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Color.lerp(context.hx.card, tone, .14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              loanWay(loan.direction),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tone),
            ),
          ),
          Text(
            loanStatusText(loan),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.hx.mutedForeground),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                tr('khata.010'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.hx.mutedForeground),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  taka(loan.remainingPaisa, d),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: lend ? context.hx.moneyGave : context.hx.moneyTook,
                  ),
                ),
              ),
            ],
          ),
          Column(
            children: [
              KhataFact(tr('khata.011'), taka(loan.principalPaisa, d)),
              KhataFact(
                tr('home.011'),
                pocketName(currentLang, loan.pocketId, pocketById(loan.pocketId).nameBn),
                leading: PocketMark(pocketId: loan.pocketId, size: 20),
              ),
              KhataFact(tr('khata.012'), formatDate(currentLang, loan.openedAt, DateStyle.stamp)),
              KhataFact(tr('khata.013'), loan.dueAt != null ? formatDate(currentLang, loan.dueAt!, DateStyle.stamp) : tr('khata.004')),
              KhataFact(tr('khata.014'), wrote(loan.writer)),
            ],
          ),
          if (changeable(loan)) loanTools(loan),
          Text(tr('khata.015'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Column(
            children: [
              for (final e in loan.events)
                KhataFact(
                  e.type == 'open' ? (lend ? tr('khata.016') : tr('khata.017')) : _backLabel(loan.direction),
                  taka(e.amountPaisa, d),
                  note: '${formatDate(currentLang, e.at, DateStyle.stamp)} · ${wrote(e.writer)}',
                  trailing: changeable(loan) && e.type == 'repayment' ? repaymentTool(e.id) : null,
                ),
            ],
          ),
          if (widget.isAdmin && loan.status != 'closed' && !loan.pending) ...[
            FieldLabel(tr('khata.018')),
            TextField(
              key: Key('repay-${loan.id}'),
              controller: _field(loan.id),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(hintText: tr('khata.019')),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => _pay(loan),
              child: Text(_backLabel(loan.direction), style: const TextStyle(fontSize: 17)),
            ),
          ],
        ],
      ),
    );
  }
}

String _backLabel(String direction) => direction == 'lend' ? tr('khata.020') : tr('khata.021');
