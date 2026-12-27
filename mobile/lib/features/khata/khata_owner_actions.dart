import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ledger/ledger_view.dart';
import '../../core/money.dart';
import '../../core/owner_run.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'khata_detail.dart';
import 'khata_owner.dart';

/// The owner's এডিট / মুছুন on one person's page (ADR-0018), as the web's PersonDetail.tsx.
mixin KhataOwnerActions on ConsumerState<KhataDetail> {
  /// Shows [note] (বদলানো হয়েছে / বাতিল হয়েছে) or [error] on the page.
  void showOutcome({String note = '', String error = ''});

  Digits get _digits => widget.digits;
  int _repayments(LoanView loan) => loan.events.where((e) => e.type == 'repayment').length;

  Future<void> _done(String note) async {
    showOutcome(note: note);
    await widget.onChanged();
  }

  Future<void> _edit(Widget sheet) async {
    showOutcome();
    final saved = await showHisabSheet<bool>(context, builder: (_) => sheet);
    if (saved == true && mounted) await _done('বদলানো হয়েছে');
  }

  Future<void> _ask({required String title, required String body, required Future<void> Function() send, VoidCallback? after}) async {
    showOutcome();
    if (!await confirmOwner(context, title: title, body: body) || !mounted) return;
    final why = await ownerRun(ref, send);
    if (!mounted) return;
    if (why.isNotEmpty) return showOutcome(error: why);
    await _done('বাতিল হয়েছে');
    after?.call();
  }

  Future<void> editPerson() => _edit(PersonEditSheet(group: widget.group));
  Future<void> editLoan(LoanView loan) => _edit(LoanEditSheet(loan: loan));

  Future<void> deletePerson() {
    final g = widget.group;
    final repaid = g.loans.fold<int>(0, (sum, loan) => sum + _repayments(loan));
    return _ask(
      title: '${g.name} কে মুছবেন?',
      body: '${formatNumber(g.loans.length, _digits)}টি ধার আর ${formatNumber(repaid, _digits)}টি ফেরত বাতিল হবে। টাকা পকেটে ফিরে যাবে।',
      send: () => ref.read(hisabApiProvider).deletePerson(g.id),
      after: widget.onGone,
    );
  }

  Future<void> voidLoan(LoanView loan) {
    final n = _repayments(loan);
    return _ask(
      title: 'এই ধার বাতিল করবেন?',
      body: n > 0 ? 'এর ${formatNumber(n, _digits)}টি ফেরতও বাতিল হবে। টাকা পকেটে ফিরে যাবে।' : 'টাকা পকেটে ফিরে যাবে।',
      send: () => ref.read(hisabApiProvider).voidLoan(loan.id),
    );
  }

  Future<void> voidRepayment(String eventId) => _ask(
    title: 'এই ফেরত বাতিল করবেন?',
    body: 'বাকি আবার বাড়বে।',
    send: () => ref.read(hisabApiProvider).voidRepayment(eventId),
  );

  /// The person's tools: none for staff or a person still waiting to sync.
  Widget personTools() => !widget.isAdmin || widget.group.pending
      ? const SizedBox.shrink()
      : OwnerTools(prefix: 'person', editLabel: 'মানুষ এডিট', voidLabel: 'মানুষ মুছুন', onEdit: editPerson, onVoid: deletePerson);

  bool changeable(LoanView loan) => widget.isAdmin && !loan.pending;

  Widget loanTools(LoanView loan) => OwnerTools(
    prefix: 'loan',
    editLabel: 'ধার এডিট',
    voidLabel: 'ধার মুছুন',
    onEdit: () => editLoan(loan),
    onVoid: () => voidLoan(loan),
    keySuffix: loan.id,
  );

  Widget repaymentTool(String eventId) => IconButton(
    key: Key('repay-void-$eventId'),
    tooltip: 'ফেরত মুছুন',
    onPressed: () => voidRepayment(eventId),
    icon: const Icon(Icons.delete_outline, size: 20),
  );
}
