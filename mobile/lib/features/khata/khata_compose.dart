import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_theme.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/kind_toggle.dart';
import '../../core/widgets/pocket_circle.dart';
import '../../core/widgets/pocket_mark.dart';
import '../../core/widgets/send_card.dart';
import '../../core/widgets/send_summary.dart';
import '../../core/widgets/taka_field.dart';
import '../shell/page_chrome.dart';
import 'khata_data.dart';
import 'khata_fields.dart';
import 'khata_logic.dart';

/// নতুন লিখি: the loan form and its summary (People.tsx `khata-loan`).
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
  bool _summary = false;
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

  void _review(int balance) {
    final problem = loanReviewProblem(
      amount: _amount.text,
      personId: widget.personId,
      direction: _direction,
      balance: balance,
    );
    setState(() {
      _error = problem;
      if (problem.isEmpty) _summary = true;
    });
  }

  Future<void> _pickDue() async {
    final start = _due.isEmpty ? nextDhakaDay() : _due;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(start),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    String two(int n) => n.toString().padLeft(2, '0');
    setState(() => _due = '${picked.year}-${two(picked.month)}-${two(picked.day)}');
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
      setState(() {
        _due = nextDhakaDay();
        _summary = false;
      });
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
    final wayLabel = _direction == 'lend' ? 'ধার দিয়েছি' : 'ধার নিয়েছি';
    if (_summary) {
      final name = widget.people.where((p) => p.id == widget.personId).firstOrNull?.name ?? '';
      return PageChrome(
        onBack: () => setState(() {
          _error = '';
          _summary = false;
        }),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SummaryTotal('৳${formatNumber((tryPaisa(_amount.text) ?? 0) / 100, digits)}'),
            SummaryRow('ধরন', wayLabel),
            SummaryRow('পকেট', pocketById(_pocket).nameBn, leading: PocketMark(pocketId: _pocket, size: 22)),
            SummaryRow('কার কাছে', name.isEmpty ? 'নাম নেই' : name),
            SummaryRow('ফেরত', _due.isEmpty ? 'দিন ঠিক নেই' : _due),
            SummaryRow('ব্যবহারযোগ্য ব্যালেন্স', taka(balance, digits)),
            if (_error.isNotEmpty) Center(child: FormError(_error)),
            const SizedBox(height: 20),
            SendSaveButton(key: const Key('khata-save'), onPressed: () => _save(balance, digits)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KindToggle(
          items: const [('lend', 'ধার দিয়েছি', false), ('borrow', 'ধার নিয়েছি', true)],
          value: _direction,
          onChanged: _way,
        ),
        SendCard(
          children: [
            CircleGrid(
              children: [
                for (final p in loanPockets(_direction))
                  PocketCircle(
                    mark: PocketMark(pocketId: p.id, size: 30),
                    name: p.nameBn,
                    tone: tintedPockets.contains(p.id) ? pocketColor(p.color) : null,
                    selected: _pocket == p.id,
                    ring: true,
                    onTap: () => setState(() => _pocket = p.id),
                  ),
              ],
            ),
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
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        if (_error.isNotEmpty) Center(child: FormError(_error)),
        const SizedBox(height: 12),
        SendNextButton(onPressed: () => _review(balance)),
      ],
    );
  }
}
