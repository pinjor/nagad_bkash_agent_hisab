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
        ? 'নাম দিন'
        : !staffPhoneOk(phone)
            ? 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'
            : pin.length != 4
                ? '৪ সংখ্যার পিন দিন'
                : !ref.read(hisabControllerProvider).online
                    ? 'কর্মচারী যোগ করতে ইন্টারনেট লাগবে'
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
        setState(() => _error = code == 'name_taken' ? 'এই নাম আছে' : code == 'phone_taken' ? 'এই ফোন আছে' : 'যোগ হয়নি');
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
      const SheetHeader(title: 'নতুন কর্মচারী'),
      StaffField(label: 'নাম', child: TextField(
        key: const Key('staff-name'),
        controller: _name,
        maxLength: 60,
        decoration: const InputDecoration(hintText: 'যেমন রহিম', counterText: ''),
      )),
      StaffField(label: 'ফোন', child: TextField(
        key: const Key('staff-phone'),
        controller: _phone,
        keyboardType: TextInputType.phone,
        inputFormatters: const [phoneDigitsFormatter],
        decoration: const InputDecoration(hintText: 'যেমন ০১৭১১০০০০০০'),
      )),
      StaffField(label: '৪ সংখ্যার পিন', child: PinInput(fieldKey: const Key('staff-pin'), controller: _pin)),
      if (widget.owner) RolePick(value: _role, onChanged: (r) => setState(() => _role = r)),
      FilledButton(
        onPressed: _add,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: const Text('যোগ করুন'),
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
    decoration: const InputDecoration(hintText: 'যেমন ২২২২'),
  );
}
