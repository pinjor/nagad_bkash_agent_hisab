import '../../core/l10n/text.dart';
import '../../core/l10n/formats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/keypad.dart';
import '../../core/widgets/pin_dots.dart';
import '../../core/ui/components.dart';
import '../../core/ui/tokens.dart';
import '../../core/theme/hisab_palette.dart';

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

  /// The pocket after the chosen one; null on the last.
  String? get _next {
    final at = seedPockets.indexWhere((p) => p.id == _pick);
    return at >= 0 && at < seedPockets.length - 1 ? seedPockets[at + 1].id : null;
  }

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
      setState(() => _error = tr('shell.050'));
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
        _error = badPin ? tr('shell.051') : tr('shell.001');
        if (badPin) _pin = '';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = ref.watch(hisabControllerProvider.select((s) => s.digits));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_pinStep)
          SheetHeader(
            title: tr('shell.054'),
            leading: TextButton(
              onPressed: () => setState(() {
                _pinStep = false;
                _error = '';
              }),
              child: Text(tr('shell.052')),
            ),
          )
        else
          SheetHeader(title: tr('shell.053')),
        if (!_pinStep) ...[
          _Figure(pocketId: _pick, paisa: _amounts[_pick] ?? 0, digits: digits),
          const SizedBox(height: 10),
          // Every pocket, four a row, with its amount; the chosen one is the keypad's target.
          LayoutBuilder(builder: (context, box) {
            final width = (box.maxWidth - 3 * 8) / 4;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in seedPockets)
                SizedBox(
                  width: width,
                  child: _PocketChip(
                    key: Key('opening-${p.id}'),
                    pocketId: p.id,
                    name: pocketName(currentLang, p.id, p.nameBn),
                    amount: taka(_amounts[p.id] ?? 0, digits),
                    chosen: _pick == p.id,
                    onTap: () => _choose(p.id),
                  ),
                ),
            ]);
          }),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Text(tr('shell.055'), style: TextStyle(fontSize: 16, color: context.hx.mutedForeground)),
              const Spacer(),
              Text(taka(_total, digits), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
          ),
          Keypad(
            value: _draft,
            onChanged: _type,
            digits: digits,
            quick: const [500, 1000, 5000],
            quickPerRow: 3,
            keyHeight: 46,
          ),
        ] else ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: PinDots(filled: _pin.length)),
          Keypad(value: _pin, onChanged: (v) => setState(() => _pin = v), pin: true, digits: digits),
        ],
        FormError(_error),
        const SizedBox(height: 8),
        Row(spacing: 8, children: [
          if (!_pinStep && _next != null)
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('opening-next'),
                onPressed: () => _choose(_next!),
                icon: HisabIcon('arrow-right', size: 18, color: context.hx.brand),
                iconAlignment: IconAlignment.end,
                label: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('opening.nextPocket'))),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              ),
            ),
          Expanded(
            child: FilledButton.icon(
              onPressed: _pinStep ? (_busy ? null : _save) : _askPin,
              icon: HisabIcon('check', color: context.hx.onBrand),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('core.021'))),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
          ),
        ]),
      ],
    );
  }
}

/// The chosen pocket, big: its mark and name, then its amount (৳ and the number apart, as নতুন হিসাব draws it).
class _Figure extends StatelessWidget {
  const _Figure({required this.pocketId, required this.paisa, required this.digits});
  final String pocketId;
  final int paisa;
  final Digits digits;

  @override
  Widget build(BuildContext context) {
    final seed = seedPockets.firstWhere((p) => p.id == pocketId);
    final big = TextStyle(fontSize: 36, fontWeight: FontWeight.w700, height: 1.1, color: context.hx.ink);
    return Container(
      key: const Key('opening-figure'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: context.hx.brandSoft, borderRadius: Hx.surfaceRadius),
      child: Column(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 8, children: [
          PocketAvatar(pocketId: pocketId, size: 26),
          Flexible(
            child: Text(pocketName(currentLang, pocketId, seed.nameBn),
                overflow: TextOverflow.ellipsis, style: context.hx.bodyStrong.copyWith(color: context.hx.brand)),
          ),
        ]),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
            Text('৳', style: big),
            Text(formatNumber(paisa / 100, digits), style: big),
          ]),
        ),
      ]),
    );
  }
}

/// One pocket in the grid: mark, name and amount; outlined when it is the keypad's target.
class _PocketChip extends StatelessWidget {
  const _PocketChip({super.key, required this.pocketId, required this.name, required this.amount, required this.chosen, required this.onTap});
  final String pocketId;
  final String name;
  final String amount;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: chosen ? context.hx.brandSoft : context.hx.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: chosen ? context.hx.brand : context.hx.border, width: chosen ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Column(mainAxisSize: MainAxisSize.min, spacing: 2, children: [
              PocketAvatar(pocketId: pocketId, size: 24),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name, maxLines: 1, style: TextStyle(fontSize: 12, color: chosen ? context.hx.brand : context.hx.ink)),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(amount, maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
      );
}
