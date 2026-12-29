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
          // One row per pocket with its amount; the chosen one is the keypad's target.
          Material(
            color: context.hx.canvas,
            borderRadius: Hx.surfaceRadius,
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              for (final p in seedPockets)
                Material(
                  key: Key('opening-${p.id}'),
                  color: _pick == p.id ? context.hx.brandSoft : Colors.transparent,
                  child: InkWell(
                    onTap: () => _choose(p.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(children: [
                        PocketAvatar(pocketId: p.id, size: 34),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(pocketName(currentLang, p.id, p.nameBn),
                              style: context.hx.bodyStrong.copyWith(color: _pick == p.id ? context.hx.brand : context.hx.ink)),
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(taka(_amounts[p.id] ?? 0, digits), style: context.hx.bodyStrong),
                          ),
                        ),
                        if (_pick == p.id) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.edit_rounded, size: 18, color: context.hx.brand),
                        ],
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Text(tr('shell.055'), style: TextStyle(fontSize: 16, color: context.hx.mutedForeground)),
              const Spacer(),
              Text(taka(_total, digits), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
          ),
          Keypad(value: _draft, onChanged: _type, digits: digits, quick: const [500, 1000, 2000, 5000, 10000, 20000]),
        ] else ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: PinDots(filled: _pin.length)),
          Keypad(value: _pin, onChanged: (v) => setState(() => _pin = v), pin: true, digits: digits),
        ],
        FormError(_error),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _pinStep ? (_busy ? null : _save) : _askPin,
          icon: HisabIcon('check', color: context.hx.onBrand),
          label: Text(tr('core.021')),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ],
    );
  }
}
