import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/theme/hisab_theme.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/pocket_circle.dart';
import '../../core/widgets/pocket_mark.dart';

/// Pockets whose bubble is tinted on the web's home (the brand logos sit on white).
const _tinted = {'CASH', 'FLEXI', 'PHARMA'};

/// The `নতুন হিসাব` button (web `.hero-add`).
class HeroAdd extends StatelessWidget {
  const HeroAdd({super.key});

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        key: const Key('hero-add'),
        onPressed: () => context.go('/entry'),
        icon: const HisabIcon('plus', color: Colors.white),
        label: const Text('নতুন হিসাব', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
      );
}

/// The owner's top card (web `.home-hero`): the balance reveal, নতুন হিসাব, and আমার পকেট.
class HomePockets extends StatefulWidget {
  const HomePockets({super.key, required this.state});
  final HisabState state;

  @override
  State<HomePockets> createState() => _HomePocketsState();
}

class _HomePocketsState extends State<HomePockets> {
  bool _peek = false;
  bool _showMoney = false;
  bool _open = false;
  Timer? _wait;

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  /// Home.tsx `revealBalance`: slide the ৳ across, show the total 460 ms later.
  void _reveal() {
    _wait?.cancel();
    if (MediaQuery.of(context).disableAnimations) {
      setState(() {
        _peek = !_peek;
        _showMoney = !_showMoney;
      });
      return;
    }
    if (_peek) {
      setState(() {
        _showMoney = false;
        _peek = false;
      });
      return;
    }
    setState(() => _peek = true);
    _wait = Timer(const Duration(milliseconds: 460), () {
      if (mounted) setState(() => _showMoney = true);
    });
  }

  Widget _peekPill(String total) {
    final still = MediaQuery.of(context).disableAnimations;
    const shape = StadiumBorder(side: BorderSide(color: HisabColors.border));
    return Material(
      key: const Key('balance-peek'),
      color: HisabColors.background,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: _reveal,
        child: Stack(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(_peek ? 12 : 39, 3, _peek ? 39 : 12, 3),
            child: SizedBox(
              height: 30,
              child: Center(
                widthFactor: 1,
                child: Text(_showMoney ? total : 'ব্যালেন্স দেখুন',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedAlign(
              duration: still ? Duration.zero : const Duration(milliseconds: 450),
              curve: const Cubic(.2, .8, .2, 1),
              alignment: _peek ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: HisabColors.primary, borderRadius: BorderRadius.circular(9)),
                alignment: Alignment.center,
                child: const Text('৳',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final v = s.view;
    String money(int paisa) => taka(paisa, s.digits);
    final total = v.totals.values.fold(0, (a, b) => a + b);

    Widget pocket(Pocket p) => PocketCircle(
          mark: PocketMark(pocketId: p.id, size: 30),
          name: p.nameBn,
          amount: money(v.totals[p.id] ?? 0),
          tone: _tinted.contains(p.id) ? pocketColor(p.color) : null,
          onTap: () => context.go('/reports?pocket=${p.id}&kind=&range=all'),
        );
    Widget dhar(String icon, String name, int amount, String kind) => PocketCircle(
          mark: HisabIcon(icon, size: 26),
          name: name,
          amount: money(amount),
          onTap: () => context.go('/reports?pocket=&kind=$kind&range=all'),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HisabColors.card,
        border: Border.all(color: HisabColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Flexible(child: Align(alignment: Alignment.centerLeft, child: _peekPill(money(total)))),
          const SizedBox(width: 10),
          const HeroAdd(),
        ]),
        const Divider(height: 28),
        const Text('আমার পকেট', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
        const SizedBox(height: 12),
        CircleGrid(children: [for (final p in seedPockets.take(4)) pocket(p)]),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          alignment: Alignment.topCenter,
          child: _open
              ? CircleGrid(children: [
                  for (final p in seedPockets.skip(4)) pocket(p),
                  dhar('hand-coins', 'ধার দিয়েছি', v.lendOpen, 'LEND'),
                  dhar('lock-keyhole', 'ধার নিয়েছি', v.borrowOpen, 'BORROW'),
                ])
              : const SizedBox(width: double.infinity),
        ),
        Center(
          child: TextButton.icon(
            onPressed: () => setState(() => _open = !_open),
            iconAlignment: IconAlignment.end,
            icon: AnimatedRotation(
              turns: _open ? .5 : 0,
              duration: const Duration(milliseconds: 200),
              child: const HisabIcon('chevron-down', size: 18, color: moreTint),
            ),
            label: Text(_open ? 'কম দেখুন' : 'আরো দেখুন',
                style: const TextStyle(color: moreTint, fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}
