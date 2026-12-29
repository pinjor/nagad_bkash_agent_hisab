import '../../core/l10n/text.dart';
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
        ? tr('core.016')
        : !staffPhoneOk(phone)
            ? tr('core.015')
            : pin.isNotEmpty && pin.length != 4
                ? tr('staff.001')
                : !ref.read(hisabControllerProvider).online
                    ? tr('core.009')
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
        setState(() => _error = code == 'name_taken' ? tr('settings.016') : code == 'phone_taken' ? tr('settings.018') : tr('khata.005'));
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
      SheetHeader(title: tr('staff.008')),
      StaffField(label: tr('shell.078'), child: TextField(
        key: const Key('staff-edit-name'),
        controller: _name,
        maxLength: 60,
        decoration: InputDecoration(hintText: tr('staff.005'), counterText: ''),
      )),
      StaffField(label: tr('shell.007'), child: TextField(
        key: const Key('staff-edit-phone'),
        controller: _phone,
        keyboardType: TextInputType.phone,
        inputFormatters: const [phoneDigitsFormatter],
        decoration: InputDecoration(hintText: tr('shell.008')),
      )),
      StaffField(label: tr('staff.009'), child: PinInput(fieldKey: const Key('staff-edit-pin'), controller: _pin)),
      Text(tr('staff.010'), style: staffHint(context)),
      if (widget.member.canSetRole) RolePick(value: _role, onChanged: (r) => setState(() => _role = r)),
      FilledButton(
        key: const Key('staff-edit-save'),
        onPressed: _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Text(tr('core.021')),
      ),
      FormError(_error),
    ],
  );
}
