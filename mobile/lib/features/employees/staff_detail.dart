import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'edit_staff_sheet.dart';
import 'role_pick.dart';
import 'staff_logic.dart';
import 'staff_parts.dart';

/// One staff member (web Employees.tsx `open`): hint, 7 stats, name/phone/PIN with
/// এডিট, বন্ধ করুন / আবার চালু করুন (ADR-0014), and the `কাজ` timeline.
/// [onSaved] replaces the member after any change.
class StaffDetail extends ConsumerStatefulWidget {
  const StaffDetail({super.key, required this.member, required this.digits, required this.onSaved});
  final StaffMember member;
  final Digits digits;
  final ValueChanged<StaffMember> onSaved;

  @override
  ConsumerState<StaffDetail> createState() => _StaffDetailState();
}

class _StaffDetailState extends ConsumerState<StaffDetail> {
  bool _seePin = false, _saved = false, _busy = false;
  String _error = '';

  bool get _online => ref.read(hisabControllerProvider).online;

  Future<void> _edit() async {
    setState(() { _saved = false; _error = ''; });
    final done = await showHisabSheet<bool>(
      context,
      builder: (_) => EditStaffSheet(member: widget.member, onSaved: widget.onSaved),
    );
    if (done == true && mounted) setState(() => _saved = true);
  }

  Future<void> _switchOff() async {
    final m = widget.member;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${m.name} কে বন্ধ করবেন?'),
        content: const Text('বন্ধ করলে আর লগইন করতে পারবে না। আগের হিসাব থেকে যাবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('থাক')),
          TextButton(
            key: const Key('staff-off-confirm'),
            style: TextButton.styleFrom(foregroundColor: HisabColors.destructive),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('বন্ধ করুন'),
          ),
        ],
      ),
    );
    if (sure == true) await _setActive(false);
  }

  Future<void> _setActive(bool active) async {
    if (_busy) return;
    if (!_online) {
      setState(() => _error = active ? 'চালু করতে ইন্টারনেট লাগবে' : 'বন্ধ করতে ইন্টারনেট লাগবে');
      return;
    }
    setState(() { _busy = true; _saved = false; _error = ''; });
    try {
      await ref.read(hisabApiProvider).setEmployeeActive(widget.member.id, active);
      widget.onSaved(widget.member.copyWith(active: active));
    } catch (_) {
      if (mounted) setState(() => _error = active ? 'চালু হয়নি' : 'বন্ধ হয়নি');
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
        if (m.isAdmin) const Align(alignment: Alignment.centerLeft, child: AdminTag()),
        Text('${m.phone.isEmpty ? 'ফোন নেই' : m.phone} · যোগ ${bnStamp(m.createdAt)}$last', style: staffHint),
        if (!m.active) const _OffBanner(),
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
            EditRow(icon: 'user', label: 'নাম', value: Text(m.name, style: staffValue)),
            EditRow(icon: 'smartphone', label: 'ফোন', value: Text(m.phone.isEmpty ? 'ফোন নেই' : m.phone, style: staffValue)),
            EditRow(
              icon: 'eye',
              label: 'পিন',
              value: Text(_seePin ? (m.pin.isEmpty ? 'এখনো সেভ নেই' : m.pin) : '••••', style: staffValue),
              actions: [
                SquareButton(
                  tip: _seePin ? 'পিন লুকান' : 'পিন দেখুন',
                  onTap: () => setState(() => _seePin = !_seePin),
                  child: HisabIcon(_seePin ? 'eye-off' : 'eye', size: 18, color: HisabColors.foreground),
                ),
              ],
            ),
            if (m.active && m.canManage)
              OutlinedButton.icon(
                key: const Key('staff-edit'),
                onPressed: _edit,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: const HisabIcon('pencil', size: 18, color: HisabColors.foreground),
                label: const Text('এডিট'),
              ),
            if (_saved) const Text('সেভ হয়েছে'),
          ],
        )),
        if (!m.canManage)
          const SizedBox.shrink()
        else if (m.active)
          OutlinedButton(
            key: const Key('staff-off'),
            onPressed: _busy ? null : _switchOff,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: HisabColors.destructive,
              side: const BorderSide(color: HisabColors.destructive),
            ),
            child: const Text('বন্ধ করুন'),
          )
        else
          FilledButton(
            key: const Key('staff-on'),
            onPressed: _busy ? null : () => _setActive(true),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('আবার চালু করুন'),
          ),
        FormError(_error),
        const Text('কাজ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        if (m.activity.isEmpty)
          const Text('এখনো কোনো কাজ নেই')
        else
          for (final row in m.activity) Text(activityLine(row, d), style: const TextStyle(fontSize: 15, height: 1.4)),
      ],
    );
  }
}

/// Says the member is switched off and what that means.
class _OffBanner extends StatelessWidget {
  const _OffBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: HisabColors.destructive.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text('বন্ধ আছে', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: HisabColors.destructive)),
        Text('লগইন করতে পারবে না। আগের হিসাব থেকে গেছে।', style: staffHint),
      ],
    ),
  );
}
