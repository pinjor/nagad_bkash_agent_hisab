import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/send_card.dart' show phoneDigitsFormatter;
import '../../core/widgets/taka_field.dart' show FieldLabel;
import 'role_pick.dart';
import 'staff_logic.dart';

/// নতুন কর্মচারী (web StaffAdd.tsx). Pops `true` once the server added them.
/// [owner] shows ভূমিকা (ADR-0022).
class AddStaffSheet extends ConsumerStatefulWidget {
  const AddStaffSheet({super.key, this.owner = false});
  final bool owner;

  @override
  ConsumerState<AddStaffSheet> createState() => _AddStaffSheetState();
}

class _AddStaffSheetState extends ConsumerState<AddStaffSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  String _error = '', _role = 'employee';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_busy) return;
    final name = _name.text.trim();
    final phone = phoneDigits(_phone.text);
    final pin = _pin.text;
    final problem = name.isEmpty
        ? tr('core.016')
        : !staffPhoneOk(phone)
            ? tr('core.015')
            : pin.length != 4
                ? tr('staff.001')
                : !ref.read(hisabControllerProvider).online
                    ? tr('staff.002')
                    : '';
    if (problem.isNotEmpty) {
      setState(() => _error = problem);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(hisabApiProvider).addEmployee(name: name, phone: phone, pin: pin, role: widget.owner ? _role : null);
      if (mounted) Navigator.of(context).pop(true);
    } catch (cause) {
      final code = cause is ApiError ? cause.code : '';
      if (mounted) {
        setState(() => _error = code == 'name_taken' ? tr('settings.016') : code == 'phone_taken' ? tr('settings.018') : tr('staff.003'));
      }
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
      SheetHeader(title: tr('staff.004')),
      StaffField(label: tr('shell.078'), child: TextField(
        key: const Key('staff-name'),
        controller: _name,
        maxLength: 60,
        decoration: InputDecoration(hintText: tr('staff.005'), counterText: ''),
      )),
      StaffField(label: tr('shell.007'), child: TextField(
        key: const Key('staff-phone'),
        controller: _phone,
        keyboardType: TextInputType.phone,
        inputFormatters: const [phoneDigitsFormatter],
        decoration: InputDecoration(hintText: tr('shell.008')),
      )),
      StaffField(label: tr('shell.009'), child: PinInput(fieldKey: const Key('staff-pin'), controller: _pin)),
      if (widget.owner) RolePick(value: _role, onChanged: (r) => setState(() => _role = r)),
      FilledButton(
        onPressed: _add,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Text(tr('staff.006')),
      ),
      FormError(_error),
    ],
  );
}

class StaffField extends StatelessWidget {
  const StaffField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [FieldLabel(label), child],
  );
}

/// A 4-digit PIN box (web `pinDigits` on every change).
class PinInput extends StatelessWidget {
  const PinInput({super.key, required this.fieldKey, required this.controller});
  final Key fieldKey;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextField(
    key: fieldKey,
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      TextInputFormatter.withFunction((old, next) {
        final text = pinDigits(next.text);
        return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
      }),
    ],
    decoration: InputDecoration(hintText: tr('staff.007')),
  );
}
