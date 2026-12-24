import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/ledger/ledger_view.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/theme/hisab_theme.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/pocket_mark.dart';
import '../../core/widgets/taka_field.dart';
import 'khata_logic.dart';

/// One person's page (People.tsx `khata-detail`): who, then each loan with its facts,
/// its history, and — for the owner — a repayment row.
class KhataDetail extends ConsumerStatefulWidget {
  const KhataDetail({
    super.key,
    required this.group,
    required this.isAdmin,
    required this.digits,
    required this.onRepaid,
  });

  final KhataGroup group;
  final bool isAdmin;
  final Digits digits;

  /// After a repayment is queued: popup with [detail], sync, reload.
  final Future<void> Function(String detail) onRepaid;

  @override
  ConsumerState<KhataDetail> createState() => _KhataDetailState();
}

class _KhataDetailState extends ConsumerState<KhataDetail> {
  final _repay = <String, TextEditingController>{};
  final _busy = <String>{};
  String _error = '';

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
      if (mounted) setState(() => _error = 'ফেরত সেভ হয়নি');
    } finally {
      _busy.remove(loan.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    const muted = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: HisabColors.mutedForeground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (_error.isNotEmpty) FormError(_error),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(g.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.25)),
            Text(g.phone.isEmpty ? 'ফোন নেই' : g.phone, style: muted),
            Text('খাতায় যোগ করেছেন ${wrote(g.writer)}', style: muted),
          ],
        ),
        if (g.loans.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'এই নামে এখনো ধার নেই।',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: HisabColors.mutedForeground),
            ),
          ),
        for (final loan in g.loans) _loanCard(loan),
      ],
    );
  }

  Widget _loanCard(LoanView loan) {
    final lend = loan.direction == 'lend';
    final tone = lend ? HisabColors.owed : HisabColors.held;
    final d = widget.digits;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HisabColors.card,
        border: Border.all(color: HisabColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Color.lerp(HisabColors.card, tone, .14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              loanWay(loan.direction),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tone),
            ),
          ),
          Text(
            loanStatusText(loan),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: HisabColors.mutedForeground),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              const Text(
                'এখন বাকি',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: HisabColors.mutedForeground),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  taka(loan.remainingPaisa, d),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: lend ? moneyGave : moneyTook,
                  ),
                ),
              ),
            ],
          ),
          Column(
            children: [
              _Fact('মোট ছিল', taka(loan.principalPaisa, d)),
              _Fact('পকেট', pocketById(loan.pocketId).nameBn, leading: PocketMark(pocketId: loan.pocketId, size: 20)),
              _Fact('কবে খোলা', bnStamp(loan.openedAt)),
              _Fact('কবে ফেরত আশা', loan.dueAt != null ? bnStamp(loan.dueAt!) : 'দিন ঠিক নেই'),
              _Fact('কে লিখেছে', wrote(loan.writer)),
            ],
          ),
          const Text('যা হয়েছে', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Column(
            children: [
              for (final e in loan.events)
                _Fact(
                  e.type == 'open' ? (lend ? 'শুরুতে দিয়েছি' : 'শুরুতে নিয়েছি') : _backLabel(loan.direction),
                  taka(e.amountPaisa, d),
                  note: '${bnStamp(e.at)} · ${wrote(e.writer)}',
                ),
            ],
          ),
          if (widget.isAdmin && loan.status != 'closed' && !loan.pending) ...[
            const FieldLabel('কত টাকা ফিরে এল'),
            TextField(
              key: Key('repay-${loan.id}'),
              controller: _field(loan.id),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: 'যেমন ১০০'),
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

String _backLabel(String direction) => direction == 'lend' ? 'ফেরত পেয়েছি' : 'ফেরত দিয়েছি';

/// `.khata-fact` / `.khata-story li`: label (with an optional [note] under it) and value.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.leading, this.note});
  final String label, value;
  final Widget? leading;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final story = note != null;
    return Container(
      constraints: BoxConstraints(minHeight: story ? 52 : 44),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: HisabColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  label,
                  style: story
                      ? const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)
                      : const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: HisabColors.mutedForeground),
                ),
                if (story)
                  Text(
                    note!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HisabColors.mutedForeground,
                    ),
                  ),
              ],
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 4)],
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
