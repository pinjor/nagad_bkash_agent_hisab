import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../shell/page_chrome.dart';
import 'add_staff_sheet.dart';
import 'staff_detail.dart';
import 'staff_parts.dart';
import '../../core/ui/pull_refresh.dart';

/// কর্মচারী (web Employees.tsx): owner only. The list, নতুন কর্মচারী, and one member's detail.
class EmployeesScreen extends ConsumerStatefulWidget {
  const EmployeesScreen({super.key});

  @override
  ConsumerState<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends ConsumerState<EmployeesScreen> {
  List<StaffMember> staff = const [];
  String openId = '', error = '';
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
      final rows = await ref.read(hisabApiProvider).employees();
      if (mounted && ticket == _loads) setState(() => staff = rows);
    } catch (_) {
      if (mounted && ticket == _loads) setState(() => error = 'তালিকা আসেনি');
    }
  }

  Future<void> _add() async {
    setState(() => error = '');
    final added = await showHisabSheet<bool>(context, builder: (_) => const AddStaffSheet());
    if (added == true) await _load();
  }

  void _saved(String id, ({String? phone, String? pin}) change) => setState(() {
    staff = [for (final m in staff) m.id == id ? _with(m, change) : m];
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(hisabControllerProvider.select((s) => s.online), (was, now) {
      if (now && was != now) unawaited(_load());
    });
    final s = ref.watch(hisabControllerProvider);
    if (s.role != 'admin') {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text('শুধু মালিক দেখতে পারেন।', style: TextStyle(fontSize: 16, color: HisabColors.mutedForeground)),
      );
    }
    final open = staff.where((m) => m.id == openId).firstOrNull;
    return PullRefresh(then: _load, child: ListView(
      physics: pullPhysics,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (open != null)
          PageChrome(
            title: open.name,
            onBack: () => setState(() => openId = ''),
            child: StaffDetail(
              key: ValueKey(open.id),
              member: open,
              digits: s.digits,
              onSaved: (change) => _saved(open.id, change),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _add,
                  icon: const HisabIcon('user-plus', size: 18, color: Colors.white),
                  label: const Text('নতুন কর্মচারী'),
                ),
              ),
              if (error.isNotEmpty) FormError(error),
              const Text('সবাই', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              Text('${formatNumber(staff.length, s.digits)} জন', style: staffHint),
              if (staff.isEmpty) const Text('এখনো কোনো কর্মচারী নেই।'),
              for (final m in staff)
                StaffListCard(
                  member: m,
                  digits: s.digits,
                  onTap: () => setState(() {
                    openId = m.id;
                    error = '';
                  }),
                ),
            ],
          ),
      ],
    ));
  }
}

StaffMember _with(StaffMember m, ({String? phone, String? pin}) c) => StaffMember(
  id: m.id,
  name: m.name,
  phone: c.phone ?? m.phone,
  pin: c.pin ?? m.pin,
  createdAt: m.createdAt,
  txnCount: m.txnCount,
  cashInPaisa: m.cashInPaisa,
  cashOutPaisa: m.cashOutPaisa,
  flexiPaisa: m.flexiPaisa,
  lendCount: m.lendCount,
  borrowCount: m.borrowCount,
  personCount: m.personCount,
  lastAt: m.lastAt,
  activity: m.activity,
);
