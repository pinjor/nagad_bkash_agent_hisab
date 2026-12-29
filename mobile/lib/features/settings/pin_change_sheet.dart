import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/keypad.dart';
import '../../core/widgets/pin_dots.dart';
import '../../core/theme/hisab_palette.dart';

/// পিন বদলান (web Settings.tsx `savePin`): old PIN, new PIN, the new PIN again.
/// Pops the new PIN when the server saved it.
class PinChangeSheet extends ConsumerStatefulWidget {
  const PinChangeSheet({super.key});

  @override
  ConsumerState<PinChangeSheet> createState() => _PinChangeSheetState();
}

class _PinChangeSheetState extends ConsumerState<PinChangeSheet> {
  static List<String> get _titles => [tr('settings.010'), tr('settings.011'), tr('settings.012')];
  int _step = 0;
  String _pin = '', _old = '', _first = '', _error = '';
  bool _busy = false;

  Future<void> _save() async {
    if (_pin.length != 4 || _busy) return;
    if (_step < 2) {
      setState(() {
        if (_step == 0) {
          _old = _pin;
        } else {
          _first = _pin;
        }
        _step++;
        _pin = '';
        _error = '';
      });
      return;
    }
    if (_first != _pin) {
      setState(() {
        _error = tr('settings.013');
        _pin = '';
      });
      return;
    }
    final next = _pin;
    setState(() => _busy = true);
    try {
      await ref.read(hisabApiProvider).changePin(_old, next);
      if (mounted) Navigator.of(context).pop(next);
    } catch (cause) {
      if (!mounted) return;
      final wrong = cause is ApiError && cause.code == 'bad_pin';
      setState(() {
        _error = wrong ? tr('settings.014') : tr('settings.015');
        _step = 0;
        _pin = _old = _first = '';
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
        SheetHeader(title: _titles[_step]),
        Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: PinDots(filled: _pin.length)),
        Keypad(value: _pin, onChanged: (v) => setState(() => _pin = v), pin: true, digits: digits),
        FormError(_error),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _pin.length == 4 ? _save : null,
          icon: HisabIcon('check', color: context.hx.onBrand),
          label: Text(tr('shell.071')),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ],
    );
  }
}
