import '../../core/l10n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../shell/page_chrome.dart';
import 'add_staff_sheet.dart';
import 'staff_detail.dart';
import 'staff_parts.dart';
import '../../core/ui/pull_refresh.dart';
import '../../core/theme/hisab_palette.dart';

/// কর্মচারী (web Employees.tsx): admins only. The list, নতুন কর্মচারী, and one member's detail.
class EmployeesScreen extends ConsumerStatefulWidget {
  const EmployeesScreen({super.key});

  @override
  ConsumerState<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends ConsumerState<EmployeesScreen> {
  List<StaffMember> staff = const [];
  String openId = '', error = '';
  bool _owner = false;
  bool _showOff = false;
  int _loads = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Web `load`, run while the owner is online.
  Future<void> _load() async {
    final s = ref.read(hisabControllerProvider);
    if (s.role != 'admin' || !s.online) return;
    final ticket = ++_loads;
    try {
      final rows = await ref.read(hisabApiProvider).employees(all: true);
      if (mounted && ticket == _loads) setState(() => staff = rows);
    } catch (_) {
      if (mounted && ticket == _loads) setState(() => error = tr('staff.011'));
    }
    // Only the owner picks ভূমিকা (ADR-0022).
    try {
      final owner = (await ref.read(hisabApiProvider).me()).owner;
      if (mounted) setState(() => _owner = owner);
    } catch (_) {}
  }

  Future<void> _add() async {
    setState(() => error = '');
    final added = await showHisabSheet<bool>(context, builder: (_) => AddStaffSheet(owner: _owner));
    if (added == true) await _load();
  }

  void _saved(StaffMember next) => setState(() {
    staff = [for (final m in staff) m.id == next.id ? next : m];
  });

  void _openMember(StaffMember m) => setState(() {
    openId = m.id;
    error = '';
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(hisabControllerProvider.select((s) => s.online), (was, now) {
      if (now && was != now) unawaited(_load());
    });
    final s = ref.watch(hisabControllerProvider);
    if (s.role != 'admin') {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(tr('staff.012'), style: TextStyle(fontSize: 16, color: context.hx.mutedForeground)),
      );
    }
    final open = staff.where((m) => m.id == openId).firstOrNull;
    final on = [for (final m in staff) if (m.active) m];
    final off = [for (final m in staff) if (!m.active) m];
    return Stack(children: [
      PullRefresh(then: _load, child: ListView(
        physics: pullPhysics,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (open != null)
            PageChrome(
              title: open.name,
              onBack: () => setState(() => openId = ''),
              child: StaffDetail(key: ValueKey(open.id), member: open, digits: s.digits, onSaved: _saved),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (error.isNotEmpty) FormError(error),
                Row(crossAxisAlignment: CrossAxisAlignment.center, spacing: 8, children: [
                  Text(tr('staff.013'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text(tr('settings.089', {'p': formatNumber(on.length, s.digits)}), style: staffHint(context)),
                ]),
                if (on.isEmpty) Text(tr('staff.014')),
                for (final m in on) StaffListCard(key: Key('staff-card-${m.id}'), member: m, digits: s.digits, onTap: () => _openMember(m)),
                if (off.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  // বন্ধ আছে stays folded until tapped: switched-off staff are rarely needed.
                  InkWell(
                    key: const Key('staff-off-fold'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _showOff = !_showOff),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(spacing: 8, children: [
                        Text(tr('staff.015'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        Expanded(child: Text(tr('staff.016', {'p': formatNumber(off.length, s.digits)}), style: staffHint(context))),
                        HisabIcon(_showOff ? 'chevron-down' : 'chevron-right', size: 18, color: context.hx.mutedForeground),
                      ]),
                    ),
                  ),
                  if (_showOff)
                    for (final m in off)
                      Opacity(
                        opacity: 0.6,
                        child: StaffListCard(key: Key('staff-card-${m.id}'), member: m, digits: s.digits, onTap: () => _openMember(m)),
                      ),
                ],
                const SizedBox(height: 96), // room above the button, so it never covers a card
              ],
            ),
        ],
      )),
      if (open == null)
        Positioned(
          right: Hx.s4,
          bottom: Hx.s4,
          child: FloatingActionButton.extended(
            key: const Key('staff-add'),
            heroTag: 'staff-add',
            backgroundColor: context.hx.brand,
            foregroundColor: context.hx.onBrand,
            onPressed: _add,
            icon: HisabIcon('user-plus', size: 20, color: context.hx.onBrand),
            label: Text(tr('staff.004'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
    ]);
  }
}
