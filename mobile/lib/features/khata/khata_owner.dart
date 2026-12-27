import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/ledger/ledger_view.dart';
import '../../core/money.dart';
import '../../core/owner_edit.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/ui/pocket_picker.dart';
import '../../core/widgets/finder.dart' show pickYmd;
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/send_card.dart' show phoneDigitsFormatter;
import '../../core/widgets/taka_field.dart';
import '../employees/add_staff_sheet.dart' show StaffField;
import 'khata_fields.dart';
import 'khata_logic.dart';

/// খাতা owner edit and বাতিল (ADR-0018), as the web's KhataEdit.tsx / PersonDetail.tsx.

/// Runs one owner change: online, synced, empty outbox (ADR-0017), then [send].
/// Returns the Bangla error to show, or '' when it went through.
Future<String> ownerRun(WidgetRef ref, Future<void> Function() send, {String repaid = ''}) async {
  try {
    final ready = await ownerReady(
      online: ref.read(hisabControllerProvider).online,
      syncNow: ref.read(hisabControllerProvider.notifier).syncNow,
      countPending: ref.read(localStoreProvider).countPending,
    );
    if (ready.isNotEmpty) return ready;
    await send();
    return '';
  } catch (cause) {
    return ownerError(cause, repaid: repaid);
  }
}

/// The থাক / মুছুন question before a বাতিল.
Future<bool> confirmOwner(BuildContext context, {required String title, required String body}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('থাক')),
          TextButton(
            key: const Key('owner-confirm'),
            style: TextButton.styleFrom(foregroundColor: HisabColors.destructive),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('মুছুন'),
          ),
        ],
      ),
    ) ==
    true;

/// এডিট and মুছুন buttons (`.staff-actions khata-owner`); keys `prefix-edit[-suffix]` / `prefix-void[-suffix]`.
class OwnerTools extends StatelessWidget {
  const OwnerTools({
    super.key,
    required this.prefix,
    required this.editLabel,
    required this.voidLabel,
    required this.onEdit,
    required this.onVoid,
    this.keySuffix = '',
  });
  final String prefix, editLabel, voidLabel, keySuffix;
  String get _tail => keySuffix.isEmpty ? '' : '-$keySuffix';
  final VoidCallback onEdit, onVoid;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: Semantics(
          label: editLabel,
          child: OutlinedButton.icon(
            key: Key('$prefix-edit$_tail'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('এডিট'),
          ),
        ),
      ),
      Expanded(
        child: Semantics(
          label: voidLabel,
          child: OutlinedButton.icon(
            key: Key('$prefix-void$_tail'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: HisabColors.destructive),
            onPressed: onVoid,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('মুছুন'),
          ),
        ),
      ),
    ],
  );
}

/// The busy flag, the error line and the সেভ button every owner sheet shares.
mixin _OwnerSheet<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  String error = '';
  bool busy = false;

  Future<void> run(Future<void> Function() send, {String repaid = ''}) async {
    if (busy) return;
    setState(() { busy = true; error = ''; });
    final why = await ownerRun(ref, send, repaid: repaid);
    if (!mounted) return;
    setState(() { busy = false; error = why; });
    if (why.isEmpty) Navigator.of(context).pop(true);
  }

  Widget saveButton(String key) => FilledButton(
    key: Key(key),
    onPressed: busy ? null : save,
    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    child: const Text('সেভ করুন'),
  );

  Future<void> save();
}

/// মানুষ এডিট: name and phone (empty, or BR-30). Pops true when saved.
class PersonEditSheet extends ConsumerStatefulWidget {
  const PersonEditSheet({super.key, required this.group});
  final KhataGroup group;

  @override
  ConsumerState<PersonEditSheet> createState() => _PersonEditSheetState();
}

class _PersonEditSheetState extends ConsumerState<PersonEditSheet> with _OwnerSheet {
  late final _name = TextEditingController(text: widget.group.name);
  late final _phone = TextEditingController(text: widget.group.phone);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Future<void> save() async {
    final name = _name.text.trim();
    final phone = phoneDigits(_phone.text);
    final why = name.isEmpty ? 'নাম দিন' : (phone.isNotEmpty && !phoneOk(phone) ? 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে' : '');
    if (why.isNotEmpty) return setState(() => error = why);
    await run(() => ref.read(hisabApiProvider).editPerson(widget.group.id, name: name, phone: phone));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      const SheetHeader(title: 'মানুষ এডিট'),
      StaffField(label: 'নাম', child: TextField(key: const Key('person-edit-name'), controller: _name, maxLength: 80, decoration: const InputDecoration(counterText: ''))),
      StaffField(label: 'ফোন', child: TextField(
        key: const Key('person-edit-phone'),
        controller: _phone,
        keyboardType: TextInputType.phone,
        maxLength: 11,
        inputFormatters: const [phoneDigitsFormatter],
        decoration: const InputDecoration(hintText: 'ফোন নম্বর, ০১ দিয়ে ১১ সংখ্যা', counterText: ''),
      )),
      saveButton('person-edit-save'),
      FormError(error),
    ],
  );
}

/// ধার এডিট: amount (not below what was repaid), pocket and due date. Pops true when saved.
class LoanEditSheet extends ConsumerStatefulWidget {
  const LoanEditSheet({super.key, required this.loan});
  final LoanView loan;

  @override
  ConsumerState<LoanEditSheet> createState() => _LoanEditSheetState();
}

class _LoanEditSheetState extends ConsumerState<LoanEditSheet> with _OwnerSheet {
  late String _pocket = widget.loan.pocketId;
  late String _due = widget.loan.dueAt == null ? '' : dhakaDay(DateTime.parse(widget.loan.dueAt!));
  late final _amount = TextEditingController(text: _typed(widget.loan.principalPaisa));

  int get _paid => widget.loan.principalPaisa - widget.loan.remainingPaisa;
  String get _repaid => taka(_paid, ref.read(hisabControllerProvider).digits);

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Future<void> save() async {
    final paisa = tryPaisa(_amount.text.trim().isEmpty ? '0' : _amount.text.trim());
    final why = paisa == null
        ? 'সঠিক টাকা লিখুন'
        : paisa == 0
            ? 'টাকার পরিমাণ দিন'
            : (paisa < _paid ? 'ফেরত হয়েছে $_repaid, এর কম করা যাবে না' : '');
    if (why.isNotEmpty) return setState(() => error = why);
    await run(
      () => ref.read(hisabApiProvider).editLoan(widget.loan.id, principalPaisa: paisa!, pocketId: _pocket, dueAt: _due.isEmpty ? null : dueStamp(_due)),
      repaid: _repaid,
    );
  }

  Future<void> _pickDue() async {
    final picked = await pickYmd(context, _due.isEmpty ? nextDhakaDay() : _due);
    if (picked != null && mounted) setState(() => _due = picked);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      const SheetHeader(title: 'ধার এডিট'),
      Text(widget.loan.direction == 'lend' ? 'ধার দিয়েছি' : 'ধার নিয়েছি', style: const TextStyle(fontWeight: FontWeight.w600)),
      PocketPicker(value: _pocket, pockets: loanPockets(widget.loan.direction), onChanged: (id) => setState(() => _pocket = id)),
      TakaField(controller: _amount, fieldKey: const Key('loan-edit-amount')),
      if (_paid > 0) Text('ফেরত হয়েছে $_repaid', style: const TextStyle(color: HisabColors.mutedForeground)),
      DueDateRow(text: dateInputText(_due), hasValue: _due.isNotEmpty, onPick: _pickDue, onClear: () => setState(() => _due = '')),
      saveButton('loan-edit-save'),
      FormError(error),
    ],
  );
}

/// `500`, or `123.45`: the amount as the owner would type it.
String _typed(int paisa) => paisa % 100 == 0 ? '${paisa ~/ 100}' : (paisa / 100).toStringAsFixed(2);
