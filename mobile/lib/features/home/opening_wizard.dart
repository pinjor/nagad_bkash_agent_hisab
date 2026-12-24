import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/theme/hisab_theme.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/keypad.dart';
import '../../core/widgets/pocket_circle.dart';
import '../../core/widgets/pocket_mark.dart';

/// শুরুর হিসাব (web OpeningWizard.tsx): an amount per pocket, then the owner's PIN,
/// checked online. Pops with the new opening's id when saved.
class OpeningWizard extends ConsumerStatefulWidget {
  const OpeningWizard({super.key});

  @override
  ConsumerState<OpeningWizard> createState() => _OpeningWizardState();
}

class _OpeningWizardState extends ConsumerState<OpeningWizard> {
  String _pick = seedPockets.first.id;
  final Map<String, int> _amounts = {};
  String _draft = '';
  String _pin = '';
  bool _pinStep = false;
  String _error = '';
  bool _busy = false;

  int get _total => _amounts.values.fold(0, (a, b) => a + b);

  static String _plain(int paisa) => paisa % 100 == 0 ? '${paisa ~/ 100}' : '${paisa / 100}';

  void _choose(String id) => setState(() {
        _error = '';
        _pick = id;
        final saved = _amounts[id] ?? 0;
        _draft = saved > 0 ? _plain(saved) : '';
      });

  void _type(String value) => setState(() {
        _draft = value;
        _amounts[_pick] = toPaisa(value.isEmpty ? '0' : value);
      });

  void _askPin() => setState(() {
        _error = '';
        _pin = '';
        _pinStep = true;
      });

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _error = '');
    if (_pin.length != 4) {
      setState(() => _error = '৪ সংখ্যার পিন দিন।');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(hisabApiProvider).checkPin(_pin);
      final shop = ref.read(hisabControllerProvider).shopName;
      final id = await ref.read(localStoreProvider).saveOpening(Map.of(_amounts), shop);
      if (mounted) Navigator.of(context).pop(id);
    } catch (cause) {
      if (!mounted) return;
      final badPin = cause is ApiError && cause.code == 'bad_pin';
      setState(() {
        _error = badPin ? 'পিন মিলেনি। আগের পিন দিন।' : 'সেভ হয়নি। আবার চেষ্টা করুন।';
        if (badPin) _pin = '';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _dots() => Semantics(
        label: 'পিন',
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < 4; i++)
            Container(
              width: 16,
              height: 16,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < _pin.length ? HisabColors.primary : Colors.transparent,
                border: Border.all(color: HisabColors.primary, width: 2),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final digits = ref.watch(hisabControllerProvider.select((s) => s.digits));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_pinStep)
          SheetHeader(
            title: 'পিন দিন',
            leading: TextButton(
              onPressed: () => setState(() {
                _pinStep = false;
                _error = '';
              }),
              child: const Text('পিছনে'),
            ),
          )
        else
          const SheetHeader(title: 'শুরুর হিসাব'),
        if (!_pinStep) ...[
          CircleGrid(children: [
            for (final p in seedPockets)
              PocketCircle(
                mark: PocketMark(pocketId: p.id, size: 30),
                name: p.nameBn,
                amount: taka(_amounts[p.id] ?? 0, digits),
                tone: pocketColor(p.color),
                selected: _pick == p.id,
                onTap: () => _choose(p.id),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              const Text('মোট', style: TextStyle(fontSize: 16, color: HisabColors.mutedForeground)),
              const Spacer(),
              Text(taka(_total, digits), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
          ),
          Keypad(value: _draft, onChanged: _type, digits: digits, quick: const [500, 1000, 2000, 5000, 10000, 20000]),
        ] else ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: _dots()),
          Keypad(value: _pin, onChanged: (v) => setState(() => _pin = v), pin: true, digits: digits),
        ],
        FormError(_error),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _pinStep ? (_busy ? null : _save) : _askPin,
          icon: const HisabIcon('check', color: Colors.white),
          label: const Text('সেভ করুন'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ],
    );
  }
}
