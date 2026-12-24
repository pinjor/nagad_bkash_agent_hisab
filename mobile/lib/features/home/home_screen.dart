import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/theme/hisab_theme.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'home_actions.dart';
import 'home_pockets.dart';
import 'opening_wizard.dart';

/// হোম (web Home.tsx).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _undo;
  String _error = '';
  bool _wantWizard = false;
  bool _wizardOpen = false;
  Timer? _undoTimer;

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  HisabController get _controller => ref.read(hisabControllerProvider.notifier);

  Future<void> _openWizard() async {
    if (_wizardOpen) return;
    _wizardOpen = true;
    final id = await showHisabSheet<String>(context, builder: (_) => const OpeningWizard(key: Key('opening-sheet')));
    _wizardOpen = false;
    if (id != null && mounted) _saved(id);
  }

  /// Home.tsx `saved`: show ফিরিয়ে নিন for 10 s and sync.
  void _saved(String id) {
    setState(() => _undo = id);
    unawaited(_controller.syncNow());
    _undoTimer?.cancel();
    _undoTimer = Timer(undoWindow, () {
      if (mounted && _undo == id) setState(() => _undo = null);
    });
  }

  Future<void> _undoOpening(String id) async {
    try {
      await undoOpening(ref.read(localStoreProvider), ref.read(hisabApiProvider), id);
      if (!mounted) return;
      setState(() {
        _undo = null;
        _wantWizard = true; // opens once the shop shows as not configured (web: wizard && canOpen)
      });
      await _controller.syncNow();
    } catch (_) {
      if (mounted) setState(() => _error = 'ফিরিয়ে নেওয়া যায়নি। আবার চেষ্টা করুন।');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(hisabControllerProvider);
    final staff = s.role == 'employee';
    final canOpen = s.role == 'admin' && !s.configured;
    if (_wantWizard && s.ready && canOpen) {
      _wantWizard = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openWizard();
      });
    }
    return Stack(children: [
      ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 96),
        children: [
          if (staff) const _StaffBanner(),
          if (!staff) ...[
            HomePockets(state: s),
            const SizedBox(height: 14),
            _TodayBand(state: s),
            const SizedBox(height: 18),
            _RecentCard(state: s, canOpen: canOpen, onOpen: _openWizard),
          ],
          FormError(_error),
        ],
      ),
      if (_undo != null && s.role == 'admin')
        Positioned(left: 12, right: 12, bottom: 12, child: _UndoToast(onUndo: () => _undoOpening(_undo!))),
    ]);
  }
}

class _StaffBanner extends StatelessWidget {
  const _StaffBanner();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: HisabColors.banner, borderRadius: BorderRadius.circular(8)),
        alignment: Alignment.centerRight,
        child: const HeroAdd(),
      );
}

/// আজকের (web `.today-band`): four cells, the ধার ones open a focused report.
class _TodayBand extends StatelessWidget {
  const _TodayBand({required this.state});
  final HisabState state;

  @override
  Widget build(BuildContext context) {
    final t = state.view.today;
    String money(int p) => taka(p, state.digits);
    Widget cell(String amount, String icon, String label, {Color? color, String? kind}) {
      final body = Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(amount, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
          ),
          const SizedBox(height: 4),
          Row(children: [
            HisabIcon(icon, size: 16, color: HisabColors.foreground),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, color: HisabColors.mutedForeground)),
            ),
          ]),
        ]),
      );
      return Material(
        color: HisabColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: HisabColors.border),
        ),
        child: kind == null
            ? body
            : InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.go('/reports?pocket=&kind=$kind&range=today'),
                child: body,
              ),
      );
    }

    Widget pair(Widget a, Widget b) =>
        Row(children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HisabColors.card,
        border: Border.all(color: HisabColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('আজকের', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        pair(cell(money(t.salePaisa), 'arrow-down-left', 'আজ ঢুকেছে'),
            cell(money(t.cashOutPaisa), 'arrow-up-right', 'আজ বের হয়েছে')),
        const SizedBox(height: 10),
        pair(cell(money(t.lendPaisa), 'hand-coins', 'আজ ধার দিয়েছি', color: moneyGave, kind: 'LEND'),
            cell(money(t.borrowPaisa), 'lock-keyhole', 'আজ ধার নিয়েছি', color: moneyTook, kind: 'BORROW')),
      ]),
    );
  }
}

/// আজকের খাতা (web `.recent-section`).
class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.state, required this.canOpen, required this.onOpen});
  final HisabState state;
  final bool canOpen;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final pending = state.pending;
    final configured = state.configured;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Text('আজকের খাতা', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        const Spacer(),
        if (pending > 0) ...[
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: HisabColors.owed, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text('${formatNumber(pending, state.digits)}টি সার্ভারে যায়নি',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: HisabColors.mutedForeground)),
          ),
        ],
      ]),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: HisabColors.card,
          border: Border.all(color: HisabColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: [
          Text(configured ? 'শুরুর হিসাব সেভ হয়েছে' : 'নতুন খাতা, নতুন শুরু',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            pending > 0
                ? 'অনলাইনে এলে ফোনের কপি মুছে যাবে'
                : configured
                    ? 'আজকের হিসাব সার্ভারে'
                    : 'আপনার পকেটে এখন কত টাকা আছে?',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: HisabColors.mutedForeground),
          ),
          if (canOpen) ...[
            const SizedBox(height: 10),
            FilledButton(
              onPressed: onOpen,
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                HisabIcon('pencil', size: 18, color: Colors.white),
                SizedBox(width: 8),
                Text('শুরুর হিসাব'),
                SizedBox(width: 8),
                HisabIcon('arrow-right', size: 18, color: Colors.white),
              ]),
            ),
          ],
        ]),
      ),
    ]);
  }
}

class _UndoToast extends StatelessWidget {
  const _UndoToast({required this.onUndo});
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) => Material(
        color: HisabColors.foreground,
        borderRadius: BorderRadius.circular(14),
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          child: Row(children: [
            const HisabIcon('check', color: Colors.white),
            const SizedBox(width: 8),
            const Expanded(child: Text('সেভ হয়েছে', style: TextStyle(color: Colors.white, fontSize: 15))),
            TextButton.icon(
              onPressed: onUndo,
              icon: const HisabIcon('undo-2', size: 18, color: Colors.white),
              label: const Text('ফিরিয়ে নিন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      );
}
