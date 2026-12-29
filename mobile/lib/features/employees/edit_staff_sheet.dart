import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/send_card.dart' show phoneDigitsFormatter;
import 'add_staff_sheet.dart' show PinInput, StaffField;
import 'role_pick.dart';
import 'staff_logic.dart';
import 'staff_parts.dart' show staffHint;

/// এডিট (ADR-0014): the owner changes a staff member's name, phone and, optionally, PIN.
/// Only changed fields are sent, in that order; it stops at the first refusal. Each
/// saved field reaches [onSaved] at once. Pops `true` when everything was saved.
class EditStaffSheet extends ConsumerStatefulWidget {
  const EditStaffSheet({super.key, required this.member, required this.onSaved});
  final StaffMember member;
  final ValueChanged<StaffMember> onSaved;

  @override
  ConsumerState<EditStaffSheet> createState() => _EditStaffSheetState();
}

class _EditStaffSheetState extends ConsumerState<EditStaffSheet> {
  late final _name = TextEditingController(text: widget.member.name);
  late final _phone = TextEditingController(text: widget.member.phone);
  final _pin = TextEditingController();
  late StaffMember _member = widget.member;
  late String _role = widget.member.role;
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _keep(StaffMember next) {
    _member = next;
    widget.onSaved(next);
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _name.text.trim();
    final phone = phoneDigits(_phone.text);
    final pin = _pin.text;
    final problem = name.isEmpty
        ? 'নাম দিন'
        : !staffPhoneOk(phone)
            ? 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'
            : pin.isNotEmpty && pin.length != 4
                ? '৪ সংখ্যার পিন দিন'
                : !ref.read(hisabControllerProvider).online
                    ? 'বদলাতে ইন্টারনেট লাগবে'
                    : '';
    if (problem.isNotEmpty) {
      setState(() => _error = problem);
      return;
    }
    setState(() => _busy = true);
    final api = ref.read(hisabApiProvider);
    final id = _member.id;
    try {
      if (name != _member.name) _keep(_member.copyWith(name: await api.setEmployeeName(id, name)));
      if (phone != _member.phone) _keep(_member.copyWith(phone: await api.setEmployeePhone(id, phone)));
      if (pin.isNotEmpty) _keep(_member.copyWith(pin: await api.setEmployeePin(id, pin)));
      if (_member.canSetRole && _role != _member.role) _keep(_member.copyWith(role: await api.setEmployeeRole(id, _role)));
      if (mounted) Navigator.of(context).pop(true);
    } catch (cause) {
      final code = cause is ApiError ? cause.code : '';
      if (mounted) {
        setState(() => _error = code == 'name_taken' ? 'এই নাম আছে' : code == 'phone_taken' ? 'এই ফোন আছে' : 'সেভ হয়নি');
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
      const SheetHeader(title: 'কর্মচারী এডিট'),
      StaffField(label: 'নাম', child: TextField(
        key: const Key('staff-edit-name'),
        controller: _name,
        maxLength: 60,
        decoration: const InputDecoration(hintText: 'যেমন রহিম', counterText: ''),
      )),
      StaffField(label: 'ফোন', child: TextField(
        key: const Key('staff-edit-phone'),
        controller: _phone,
        keyboardType: TextInputType.phone,
        inputFormatters: const [phoneDigitsFormatter],
        decoration: const InputDecoration(hintText: 'যেমন ০১৭১১০০০০০০'),
      )),
      StaffField(label: 'নতুন পিন', child: PinInput(fieldKey: const Key('staff-edit-pin'), controller: _pin)),
      Text('পিন খালি রাখলে আগের পিনই থাকবে', style: staffHint(context)),
      if (widget.member.canSetRole) RolePick(value: _role, onChanged: (r) => setState(() => _role = r)),
      FilledButton(
        key: const Key('staff-edit-save'),
        onPressed: _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: const Text('সেভ করুন'),
      ),
      FormError(_error),
    ],
  );
}
