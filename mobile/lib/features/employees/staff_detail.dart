import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/send_card.dart' show phoneDigitsFormatter;
import 'add_staff_sheet.dart' show PinInput;
import 'staff_logic.dart';
import 'staff_parts.dart';

/// One staff member (web Employees.tsx `open`): hint, 7 stats, phone and PIN
/// changes, and the `কাজ` timeline. [onSaved] replaces the member after a change.
class StaffDetail extends ConsumerStatefulWidget {
  const StaffDetail({super.key, required this.member, required this.digits, required this.onSaved});
  final StaffMember member;
  final Digits digits;
  final ValueChanged<({String? phone, String? pin})> onSaved;

  @override
  ConsumerState<StaffDetail> createState() => _StaffDetailState();
}

class _StaffDetailState extends ConsumerState<StaffDetail> {
  bool _phoneFor = false, _pinFor = false, _seePin = false, _phoneSaved = false, _pinSaved = false, _busy = false;
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  String _error = '';

  @override
  void dispose() {
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  bool get _online => ref.read(hisabControllerProvider).online;

  Future<void> _phoneTap() async {
    if (!_phoneFor) {
      _phone.text = widget.member.phone;
      setState(() { _phoneFor = true; _phoneSaved = false; _error = ''; });
      return;
    }
    final next = phoneDigits(_phone.text);
    if (!staffPhoneOk(next)) {
      setState(() => _error = 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে');
      return;
    }
    if (!_online) {
      setState(() => _error = 'ফোন বদলাতে ইন্টারনেট লাগবে');
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final saved = await ref.read(hisabApiProvider).setEmployeePhone(widget.member.id, next);
      widget.onSaved((phone: saved, pin: null));
      if (mounted) setState(() { _phoneFor = false; _phoneSaved = true; _error = ''; });
    } catch (cause) {
      if (mounted) setState(() => _error = cause is ApiError && cause.code == 'phone_taken' ? 'এই ফোন আছে' : 'ফোন বদলায়নি');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pinTap() async {
    if (!_pinFor) {
      _pin.clear();
      setState(() { _pinFor = true; _pinSaved = false; _error = ''; });
      return;
    }
    final next = _pin.text;
    if (next.length != 4) {
      setState(() => _error = '৪ সংখ্যার পিন দিন');
      return;
    }
    if (!_online) {
      setState(() => _error = 'পিন বদলাতে ইন্টারনেট লাগবে');
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final saved = await ref.read(hisabApiProvider).setEmployeePin(widget.member.id, next);
      widget.onSaved((phone: null, pin: saved));
      if (mounted) setState(() { _pinFor = false; _pinSaved = true; _seePin = true; _error = ''; });
    } catch (_) {
      if (mounted) setState(() => _error = 'পিন বদলায়নি');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.member;
    final d = widget.digits;
    final last = m.lastAt == null ? '' : ' · শেষ কাজ ${bnStamp(m.lastAt!)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text('${m.phone.isEmpty ? 'ফোন নেই' : m.phone} · যোগ ${bnStamp(m.createdAt)}$last', style: staffHint),
        StaffCard(title: 'হিসাব', child: StatTiles(tiles: [
          ('in', 'ঢুকিয়েছে', taka(m.cashInPaisa, d)),
          ('out', 'বের করেছে', taka(m.cashOutPaisa, d)),
          ('flexi', 'ফ্লেক্সি', taka(m.flexiPaisa, d)),
          ('loan', 'ধার দিয়েছে', '${formatNumber(m.lendCount, d)}টি'),
          ('loan', 'ধার নিয়েছে', '${formatNumber(m.borrowCount, d)}টি'),
          ('in', 'মানুষ', '${formatNumber(m.personCount, d)} জন'),
          ('in', 'মোট হিসাব', '${formatNumber(m.txnCount, d)}টি'),
        ])),
        StaffCard(child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            EditRow(
              icon: 'smartphone',
              label: 'ফোন',
              value: _phoneFor
                  ? TextField(
                      key: const Key('staff-next-phone'),
                      controller: _phone,
                      autofocus: true,
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [phoneDigitsFormatter],
                      decoration: const InputDecoration(hintText: 'যেমন ০১৭১১০০০০০০'),
                    )
                  : Text(m.phone.isEmpty ? 'ফোন নেই' : m.phone, style: staffValue),
              actions: [
                if (_phoneFor) FieldCloseButton(onTap: () => setState(() => _phoneFor = false)),
                SquareButton(
                  tip: _phoneFor ? 'ফোন সেভ করুন' : 'ফোন বদলান',
                  onTap: _phoneTap,
                  child: HisabIcon(_phoneFor ? 'check' : 'pencil', size: 18, color: HisabColors.foreground),
                ),
              ],
            ),
            EditRow(
              icon: 'eye',
              label: 'পিন',
              value: _pinFor
                  ? PinInput(fieldKey: const Key('staff-next-pin'), controller: _pin)
                  : Text(_seePin ? (m.pin.isEmpty ? 'এখনো সেভ নেই' : m.pin) : '••••', style: staffValue),
              actions: [
                SquareButton(
                  tip: _seePin ? 'পিন লুকান' : 'পিন দেখুন',
                  onTap: () => setState(() => _seePin = !_seePin),
                  child: HisabIcon(_seePin ? 'eye-off' : 'eye', size: 18, color: HisabColors.foreground),
                ),
                if (_pinFor) FieldCloseButton(onTap: () => setState(() => _pinFor = false)),
                SquareButton(
                  key: const Key('pin-change'),
                  onTap: _pinTap,
                  child: _pinFor
                      ? const HisabIcon('check', size: 18, color: HisabColors.foreground)
                      : const Text('বদলান'),
                ),
              ],
            ),
            if (_phoneSaved) const Text('ফোন বদলেছে'),
            if (_pinSaved) const Text('পিন বদলেছে'),
          ],
        )),
        const Text('কাজ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        if (m.activity.isEmpty)
          const Text('এখনো কোনো কাজ নেই')
        else
          for (final row in m.activity) Text(activityLine(row, d), style: const TextStyle(fontSize: 15, height: 1.4)),
        FormError(_error),
      ],
    );
  }
}
