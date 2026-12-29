import '../../core/l10n/text.dart';
import '../../core/l10n/formats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'edit_staff_sheet.dart';
import 'role_pick.dart';
import 'staff_logic.dart';
import 'staff_parts.dart';
import '../../core/theme/hisab_palette.dart';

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
        title: Text(tr('staff.018', {'name': m.name})),
        content: Text(tr('staff.019')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('shell.043'))),
          TextButton(
            key: const Key('staff-off-confirm'),
            style: TextButton.styleFrom(foregroundColor: context.hx.destructive),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr('core.028')),
          ),
        ],
      ),
    );
    if (sure == true) await _setActive(false);
  }

  Future<void> _setActive(bool active) async {
    if (_busy) return;
    if (!_online) {
      setState(() => _error = active ? tr('staff.020') : tr('staff.021'));
      return;
    }
    setState(() { _busy = true; _saved = false; _error = ''; });
    try {
      await ref.read(hisabApiProvider).setEmployeeActive(widget.member.id, active);
      widget.onSaved(widget.member.copyWith(active: active));
    } catch (_) {
      if (mounted) setState(() => _error = active ? tr('staff.022') : tr('staff.023'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.member;
    final d = widget.digits;
    final last = m.lastAt == null ? '' : tr('staff.024', {'p': formatDate(currentLang, m.lastAt!, DateStyle.stamp)});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (m.isAdmin) const Align(alignment: Alignment.centerLeft, child: AdminTag()),
        Text(tr('staff.025', {'p': m.phone.isEmpty ? tr('khata.007') : m.phone, 'p2': formatDate(currentLang, m.createdAt, DateStyle.stamp), 'last': last}), style: staffHint(context)),
        if (!m.active) const _OffBanner(),
        StaffCard(title: tr('reports.029'), child: StatTiles(tiles: [
          ('in', tr('staff.026'), taka(m.cashInPaisa, d)),
          ('out', tr('staff.027'), taka(m.cashOutPaisa, d)),
          ('flexi', tr('staff.028'), taka(m.flexiPaisa, d)),
          ('loan', tr('staff.029'), tr('staff.030', {'p': formatNumber(m.lendCount, d)})),
          ('loan', tr('staff.031'), tr('staff.030', {'p': formatNumber(m.borrowCount, d)})),
          ('in', tr('staff.032'), tr('settings.089', {'p': formatNumber(m.personCount, d)})),
          ('in', tr('staff.033'), tr('staff.030', {'p': formatNumber(m.txnCount, d)})),
        ])),
        StaffCard(child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            EditRow(icon: 'user', label: tr('shell.078'), value: Text(m.name, style: staffValue)),
            EditRow(icon: 'smartphone', label: tr('shell.007'), value: Text(m.phone.isEmpty ? tr('khata.007') : m.phone, style: staffValue)),
            EditRow(
              icon: 'eye',
              label: tr('core.032'),
              value: Text(_seePin ? (m.pin.isEmpty ? tr('staff.034') : m.pin) : '••••', style: staffValue),
              actions: [
                SquareButton(
                  tip: _seePin ? tr('settings.022') : tr('settings.023'),
                  onTap: () => setState(() => _seePin = !_seePin),
                  child: HisabIcon(_seePin ? 'eye-off' : 'eye', size: 18, color: context.hx.foreground),
                ),
              ],
            ),
            if (m.active && m.canManage)
              OutlinedButton.icon(
                key: const Key('staff-edit'),
                onPressed: _edit,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: HisabIcon('pencil', size: 18, color: context.hx.foreground),
                label: Text(tr('khata.052')),
              ),
            if (_saved) Text(tr('home.020')),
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
              foregroundColor: context.hx.destructive,
              side: BorderSide(color: context.hx.destructive),
            ),
            child: Text(tr('core.028')),
          )
        else
          FilledButton(
            key: const Key('staff-on'),
            onPressed: _busy ? null : () => _setActive(true),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: Text(tr('staff.035')),
          ),
        FormError(_error),
        Text(tr('staff.036'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        if (m.activity.isEmpty)
          Text(tr('staff.037'))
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
      color: context.hx.destructive.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(tr('staff.015'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.hx.destructive)),
        Text(tr('staff.038'), style: staffHint(context)),
      ],
    ),
  );
}
