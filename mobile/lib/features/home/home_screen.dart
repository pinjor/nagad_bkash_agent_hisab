import 'backup_reminder.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'home_actions.dart';
import 'home_pockets.dart';
import 'opening_wizard.dart';
import '../../core/ui/pull_refresh.dart';
import '../../core/theme/hisab_palette.dart';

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
      PullRefresh(child: ListView(
        physics: pullPhysics,
        padding: const EdgeInsets.fromLTRB(Hx.s4, Hx.s2, Hx.s4, 96),
        children: [
          if (staff) const _StaffWelcome(),
          if (!staff) ...[
            if (canOpen) _StartCard(onOpen: _openWizard),
            const BackupReminder(),
            if (s.pending > 0) _PendingNote(pending: s.pending, digits: s.digits),
            BalanceCard(state: s),
            HxSection(title: 'আজকের', child: _TodayGroup(state: s)),
            HxSection(title: 'ধার', child: DharPair(state: s)),
            HxSection(title: 'পকেট', child: PocketList(state: s)),
          ],
        ],
      )),
      // Floats over the list so it shows however far the page is scrolled.
      if (_error.isNotEmpty)
        Positioned(
          left: 12,
          right: 12,
          bottom: _undo != null ? 76 : 12,
          child: Material(
            key: const Key('home-error'),
            color: context.hx.moneyOutSoft,
            borderRadius: BorderRadius.circular(14),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: FormError(_error)),
          ),
        ),
      if (_undo != null && s.role == 'admin')
        Positioned(left: 12, right: 12, bottom: 12, child: _UndoToast(onUndo: () => _undoOpening(_undo!))),
    ]);
  }
}

/// Staff home: one clear job, write a new entry.
class _StaffWelcome extends StatelessWidget {
  const _StaffWelcome();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Hx.s4),
        child: Material(
          color: context.hx.surface,
          borderRadius: Hx.surfaceRadius,
          child: Padding(
            padding: const EdgeInsets.all(Hx.s5),
            child: Column(children: [
              const HxBadge(icon: 'plus', size: 64),
              const SizedBox(height: Hx.s3),
              Text('টাকা ঢোকান বা বের করুন', style: context.hx.heading, textAlign: TextAlign.center),
              const SizedBox(height: Hx.s5),
              const HeroAdd(),
              const SizedBox(height: Hx.s2),
              TextButton(onPressed: () => context.go('/reports'), child: const Text('আগের হিসাব')),
            ]),
          ),
        ),
      );
}

/// আজকের (web `.today-band`): four figures in one surface; the ধার ones open today's report.
class _TodayGroup extends ConsumerWidget {
  const _TodayGroup({required this.state});
  final HisabState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(balanceShownProvider);
    final t = state.view.today;
    Widget cell(int paisa, String icon, String label, MoneyKind tone, {String? kind}) {
      final body = Padding(
        padding: const EdgeInsets.all(Hx.s4),
        child: Row(children: [
          HxBadge(icon: icon, tone: tone, size: 34),
          const SizedBox(width: Hx.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.hx.caption),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(shownMoney(shown, paisa, state.digits), style: context.hx.bodyStrong.copyWith(fontSize: 17)),
              ),
            ]),
          ),
        ]),
      );
      return Expanded(
        child: kind == null
            ? body
            : InkWell(onTap: () => context.go('/reports?pocket=&kind=$kind&range=today'), child: body),
      );
    }

    return Material(
      color: context.hx.surface,
      borderRadius: Hx.surfaceRadius,
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            cell(t.salePaisa, 'arrow-down-left', 'আজ ঢুকেছে', MoneyKind.moneyIn),
            const VerticalDivider(width: 1),
            cell(t.cashOutPaisa, 'arrow-up-right', 'আজ বের হয়েছে', MoneyKind.moneyOut),
          ]),
        ),
        const Divider(height: 1),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            cell(t.lendPaisa, 'hand-coins', 'আজ ধার দিয়েছি', MoneyKind.lent, kind: 'LEND'),
            const VerticalDivider(width: 1),
            cell(t.borrowPaisa, 'lock-keyhole', 'আজ ধার নিয়েছি', MoneyKind.borrowed, kind: 'BORROW'),
          ]),
        ),
      ]),
    );
  }
}

/// A new shop's first step: শুরুর হিসাব. Shown only while the shop is not set up.
class _StartCard extends StatelessWidget {
  const _StartCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Hx.s3),
        child: Container(
          key: const Key('start-card'),
          padding: const EdgeInsets.all(Hx.s4),
          decoration: BoxDecoration(color: context.hx.brandSoft, borderRadius: Hx.surfaceRadius),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('নতুন খাতা, নতুন শুরু', style: context.hx.heading),
            const SizedBox(height: 2),
            Text('আপনার পকেটে এখন কত টাকা আছে?', style: context.hx.label),
            const SizedBox(height: Hx.s3),
            FilledButton.icon(
              onPressed: onOpen,
              icon: HisabIcon('pencil', size: 18, color: context.hx.onBrand),
              label: const Text('শুরুর হিসাব'),
            ),
          ]),
        ),
      );
}

/// Entries still only on this phone.
class _PendingNote extends StatelessWidget {
  const _PendingNote({required this.pending, required this.digits});
  final int pending;
  final Digits digits;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Hx.s3),
        child: Container(
          key: const Key('pending-note'),
          padding: const EdgeInsets.symmetric(horizontal: Hx.s4, vertical: Hx.s3),
          decoration: BoxDecoration(color: context.hx.warnSoft, borderRadius: Hx.surfaceRadius),
          child: Row(children: [
            Icon(Icons.cloud_upload_outlined, color: context.hx.warn, size: 22),
            const SizedBox(width: Hx.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${formatNumber(pending, digits)}টি সার্ভারে যায়নি',
                    style: context.hx.bodyStrong.copyWith(color: context.hx.warn)),
                Text('অনলাইনে এলে ফোনের কপি মুছে যাবে', style: context.hx.caption),
              ]),
            ),
          ]),
        ),
      );
}

class _UndoToast extends StatelessWidget {
  const _UndoToast({required this.onUndo});
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) => Material(
        color: context.hx.toast,
        borderRadius: BorderRadius.circular(14),
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          child: Row(children: [
            HisabIcon('check', color: context.hx.onInk),
            const SizedBox(width: 8),
            Expanded(child: Text('সেভ হয়েছে', style: TextStyle(color: context.hx.onInk, fontSize: 15))),
            TextButton.icon(
              onPressed: onUndo,
              icon: HisabIcon('undo-2', size: 18, color: context.hx.onInk),
              label: Text('ফিরিয়ে নিন', style: TextStyle(color: context.hx.onInk, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      );
}
