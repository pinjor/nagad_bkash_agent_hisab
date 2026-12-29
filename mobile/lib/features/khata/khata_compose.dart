import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/ui/components.dart';
import '../../core/ui/pocket_picker.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/finder.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/kind_toggle.dart';
import '../../core/widgets/send_card.dart';
import '../../core/widgets/send_summary.dart';
import '../../core/widgets/taka_field.dart';
import 'khata_data.dart';
import 'khata_fields.dart';
import 'khata_logic.dart';
import '../../core/theme/hisab_palette.dart';

/// নতুন লিখি: the loan form, confirmed in a sheet (People.tsx `khata-loan`).
class KhataCompose extends ConsumerStatefulWidget {
  const KhataCompose({
    super.key,
    required this.people,
    required this.personId,
    required this.onPerson,
    required this.onAddPerson,
    required this.onSaved,
  });

  final List<KhataPerson> people;
  final String personId;
  final ValueChanged<String> onPerson;
  final VoidCallback onAddPerson;

  /// After the loan is queued: show [detail] in the popup, switch pane, sync, reload.
  final Future<void> Function(String detail) onSaved;

  @override
  ConsumerState<KhataCompose> createState() => _KhataComposeState();
}

class _KhataComposeState extends ConsumerState<KhataCompose> {
  final _amount = TextEditingController();
  String _direction = 'lend';
  String _pocket = 'CASH';
  String _due = nextDhakaDay();
  bool _confirming = false;
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _way(String direction) => setState(() {
    _direction = direction;
    if (direction == 'borrow' && _pocket == 'FLEXI') _pocket = 'CASH';
  });

  /// পরবর্তী: check the loan, then ask in the confirm sheet (ADR-0012) and save.
  Future<void> _review(int balance, Digits digits) async {
    final problem = loanReviewProblem(
      amount: _amount.text,
      personId: widget.personId,
      direction: _direction,
      balance: balance,
    );
    setState(() => _error = problem);
    if (problem.isNotEmpty || _confirming) return;
    _confirming = true;
    final name = widget.people.where((p) => p.id == widget.personId).firstOrNull?.name ?? '';
    final way = _direction == 'lend' ? 'ধার দিয়েছি' : 'ধার নিয়েছি';
    final ok = await showConfirmSheet(
      context,
      title: way,
      amount: '৳${formatNumber((tryPaisa(_amount.text) ?? 0) / 100, digits)}',
      tone: _direction == 'lend' ? MoneyKind.lent : MoneyKind.borrowed,
      lines: [
        ConfirmLine('ধরন', way),
        ConfirmLine('পকেট', pocketById(_pocket).nameBn, pocketId: _pocket),
        ConfirmLine('কার কাছে', name.isEmpty ? 'নাম নেই' : name),
        ConfirmLine('ফেরত', _due.isEmpty ? 'দিন ঠিক নেই' : _due),
        ConfirmLine('ব্যবহারযোগ্য ব্যালেন্স', taka(balance, digits)),
      ],
      confirmKey: const Key('khata-save'),
    );
    _confirming = false;
    if (ok && mounted) await _save(balance, digits);
  }

  Future<void> _pickDue() async {
    final picked = await pickYmd(context, _due.isEmpty ? nextDhakaDay() : _due);
    if (picked != null && mounted) setState(() => _due = picked);
  }

  Future<void> _save(int balance, Digits digits) async {
    if (_busy) return; // one tap, one row (Plan 3 safety fix)
    _busy = true;
    setState(() => _error = '');
    try {
      final problem = loanSaveProblem(
        amount: _amount.text,
        personId: widget.personId,
        direction: _direction,
        pocket: _pocket,
        balance: balance,
      );
      if (problem.isNotEmpty) {
        setState(() => _error = problem);
        return;
      }
      final principal = tryPaisa(_amount.text)!;
      final direction = _direction;
      await ref
          .read(localStoreProvider)
          .queueLoan(
            personId: widget.personId,
            direction: direction,
            principalPaisa: principal,
            pocketId: _pocket,
            dueAt: _due.isEmpty ? null : dueStamp(_due),
          );
      if (!mounted) return;
      _amount.clear();
      setState(() => _due = nextDhakaDay());
      await widget.onSaved('${loanWay(direction)} · ${taka(principal, digits)}');
    } catch (_) {
      if (mounted) setState(() => _error = 'সেভ হয়নি');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(hisabControllerProvider);
    final balance = s.view.total;
    final digits = s.digits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KindToggle(
          items: const [('lend', 'ধার দিয়েছি', false), ('borrow', 'ধার নিয়েছি', true)],
          value: _direction,
          onChanged: _way,
        ),
        const SizedBox(height: Hx.s4),
        PocketPicker(
          value: _pocket,
          pockets: loanPockets(_direction),
          onChanged: (id) => setState(() => _pocket = id),
        ),
        SendCard(
          children: [
            const FieldLabel('কার কাছে'),
            PersonPicker(
              people: widget.people,
              value: widget.personId,
              onChanged: widget.onPerson,
              onAdd: widget.onAddPerson,
            ),
          ],
        ),
        SendCard(
          children: [
            TakaField(controller: _amount, fieldKey: const Key('khata-amount')),
            DueDateRow(
              text: dateInputText(_due),
              hasValue: _due.isNotEmpty,
              onPick: _pickDue,
              onClear: () {
                setState(() => _due = '');
              },
            ),
            Text(
              'ব্যবহারযোগ্য ব্যালেন্স: ${taka(balance, digits)}',
              textAlign: TextAlign.center,
              style: context.hx.label,
            ),
          ],
        ),
        if (_error.isNotEmpty) Center(child: FormError(_error)),
        const SizedBox(height: 12),
        SendNextButton(onPressed: () => _review(balance, digits)),
      ],
    );
  }
}
