import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/owner_edit.dart';
import '../../core/providers.dart';
import '../../core/ui/pocket_picker.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/send_card.dart' show phoneDigitsFormatter;
import '../../core/widgets/taka_field.dart';
import '../employees/add_staff_sheet.dart' show StaffField;
import 'report_logic.dart';

bool _ownPhone(String pocket) => pocket == 'PHARMA' || pocket == 'MOBILE';

/// `500`, or `123.45`: the amount as the owner would type it.
String _typed(int paisa) => paisa % 100 == 0 ? '${paisa ~/ 100}' : (paisa / 100).toStringAsFixed(2);

/// হিসাব এডিট (ADR-0017), as the web's EntryEdit: amount, pocket, and ফোন — or the
/// ওষুধ / মোবাইল text. The kind stays. Pops the saved [EntryChange].
class EntryEditSheet extends ConsumerStatefulWidget {
  const EntryEditSheet({super.key, required this.line});
  final ReportLine line;

  @override
  ConsumerState<EntryEditSheet> createState() => _EntryEditSheetState();
}

class _EntryEditSheetState extends ConsumerState<EntryEditSheet> {
  late String _pocket = widget.line.pocketId;
  late final _amount = TextEditingController(text: _typed(widget.line.amountPaisa));
  late final _phone = TextEditingController(text: widget.line.phone);
  late final _item = TextEditingController(text: widget.line.party);
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _phone.dispose();
    _item.dispose();
    super.dispose();
  }

  String _problem(int? paisa) {
    if (paisa == null) return 'সঠিক টাকা লিখুন';
    if (paisa == 0) return 'টাকার পরিমাণ দিন';
    if (_pocket == 'PHARMA' && _item.text.trim().isEmpty) return 'ওষুধের নাম দিন';
    if (_pocket == 'MOBILE' && _item.text.trim().isEmpty) return 'মোবাইলের নাম দিন';
    if (!_ownPhone(_pocket) && !phoneOk(_phone.text)) return 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে';
    return '';
  }

  Future<void> _save() async {
    if (_busy) return;
    final paisa = tryPaisa(_amount.text.trim());
    final why = _problem(paisa);
    if (why.isNotEmpty) {
      setState(() => _error = why);
      return;
    }
    setState(() { _busy = true; _error = ''; });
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
      final own = _ownPhone(_pocket);
      final done = await ref.read(hisabApiProvider).editEntry(
            widget.line.id,
            EntryChange(amountPaisa: paisa!, pocketId: _pocket, phone: own ? '' : phoneDigits(_phone.text), party: own ? _item.text.trim() : ''),
          );
      if (mounted) Navigator.of(context).pop(done);
    } catch (cause) {
      if (mounted) setState(() => _error = ownerError(cause));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      const SheetHeader(title: 'হিসাব এডিট'),
      Text(kindLabel[widget.line.txnType] ?? widget.line.txnType, style: const TextStyle(fontWeight: FontWeight.w600)),
      PocketPicker(value: _pocket, onChanged: (id) => setState(() => _pocket = id)),
      TakaField(controller: _amount, fieldKey: const Key('entry-edit-amount')),
      if (!_ownPhone(_pocket))
        StaffField(label: 'ফোন', child: TextField(
          key: const Key('entry-edit-phone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          maxLength: 11,
          inputFormatters: const [phoneDigitsFormatter],
          decoration: const InputDecoration(hintText: 'ফোন নম্বর, ০১ দিয়ে ১১ সংখ্যা', counterText: ''),
        )),
      if (_ownPhone(_pocket))
        StaffField(label: _pocket == 'PHARMA' ? 'ওষুধের নাম ও পরিমাণ' : 'মোবাইলের নাম', child: TextField(
          key: const Key('entry-edit-item'),
          controller: _item,
          maxLength: 80,
          decoration: InputDecoration(hintText: _pocket == 'PHARMA' ? 'যেমন নাপা × ২' : 'যেমন Symphony Z60', counterText: ''),
        )),
      FilledButton(
        key: const Key('entry-edit-save'),
        onPressed: _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: const Text('সেভ করুন'),
      ),
      FormError(_error),
    ],
  );
}
