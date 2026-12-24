import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_icon.dart';

/// Whether the owner chose to show money on হোম. Lasts until the app closes.
final balanceShownProvider = StateProvider<bool>((ref) => false);

/// The `নতুন হিসাব` button (web `.hero-add`), full width on the staff home.
class HeroAdd extends StatelessWidget {
  const HeroAdd({super.key});

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        key: const Key('hero-add'),
        onPressed: () => context.go('/entry'),
        icon: const HisabIcon('plus', color: Colors.white),
        label: const Text('নতুন হিসাব'),
        style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
      );
}

/// `৳ ••••` while money is hidden.
String shownMoney(bool shown, int paisa, Digits digits) => shown ? taka(paisa, digits) : '৳ ••••';

/// The total across the seven pockets on a solid brand card. Tap shows or hides money
/// on the whole page (ব্যালেন্স দেখুন).
class BalanceCard extends ConsumerWidget {
  const BalanceCard({super.key, required this.state});
  final HisabState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(balanceShownProvider);
    final total = state.view.totals.values.fold(0, (a, b) => a + b);
    return Material(
      key: const Key('balance-peek'),
      color: Hx.brand,
      borderRadius: Hx.surfaceRadius,
      child: InkWell(
        borderRadius: Hx.surfaceRadius,
        onTap: () => ref.read(balanceShownProvider.notifier).state = !shown,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Hx.s5, Hx.s4, Hx.s4, Hx.s5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('আমার পকেট',
                  style: TextStyle(color: Color(0xFFCFE3D8), fontSize: 14, fontWeight: FontWeight.w500)),
              const Spacer(),
              Icon(shown ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white, size: 22),
            ]),
            const SizedBox(height: Hx.s2),
            AnimatedSwitcher(
              duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 220),
              child: shown
                  ? FittedBox(
                      key: const Key('balance-total'),
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(taka(total, state.digits),
                          style: Hx.display.copyWith(color: Colors.white, fontSize: 36)),
                    )
                  : Container(
                      key: const Key('balance-hidden'),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(40)),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('৳', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                        SizedBox(width: Hx.s2),
                        Text('ব্যালেন্স দেখুন',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The seven pockets as rows; each opens that pocket's report.
class PocketList extends ConsumerWidget {
  const PocketList({super.key, required this.state});
  final HisabState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(balanceShownProvider);
    return HxGroup(children: [
      for (final p in seedPockets)
        HxRow(
          key: Key('home-pocket-${p.id}'),
          leading: PocketAvatar(pocketId: p.id),
          title: p.nameBn,
          trailing: Text(shownMoney(shown, state.view.totals[p.id] ?? 0, state.digits), style: Hx.bodyStrong),
          chevron: true,
          onTap: () => context.go('/reports?pocket=${p.id}&kind=&range=all'),
        ),
    ]);
  }
}

/// ধার দিয়েছি / ধার নিয়েছি side by side; each opens the loan report.
class DharPair extends ConsumerWidget {
  const DharPair({super.key, required this.state});
  final HisabState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(balanceShownProvider);
    Widget tile(String icon, String label, int paisa, MoneyKind tone, String kind) => Expanded(
          child: Material(
            color: Hx.surface,
            borderRadius: Hx.surfaceRadius,
            child: InkWell(
              key: Key('home-dhar-$kind'),
              borderRadius: Hx.surfaceRadius,
              onTap: () => context.go('/reports?pocket=&kind=$kind&range=all'),
              child: Padding(
                padding: const EdgeInsets.all(Hx.s4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  HxBadge(icon: icon, tone: tone, size: 36),
                  const SizedBox(height: Hx.s3),
                  Text(label, style: Hx.label),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(shownMoney(shown, paisa, state.digits),
                        style: Hx.heading.copyWith(color: moneyColor(tone), fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ),
          ),
        );
    return Row(children: [
      tile('hand-coins', 'ধার দিয়েছি', state.view.lendOpen, MoneyKind.lent, 'LEND'),
      const SizedBox(width: Hx.s3),
      tile('lock-keyhole', 'ধার নিয়েছি', state.view.borrowOpen, MoneyKind.borrowed, 'BORROW'),
    ]);
  }
}
