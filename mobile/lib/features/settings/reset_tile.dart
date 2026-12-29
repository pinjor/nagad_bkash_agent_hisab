import '../../core/l10n/text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/l10n/stored.dart';
import '../../core/money.dart' show dhakaToday;
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../employees/add_staff_sheet.dart' show StaffField;
import '../employees/staff_logic.dart' show pinDigits;
import 'backup_tile.dart' show takeBackup;
import 'settings_parts.dart';
import '../../core/theme/hisab_palette.dart';

String get resetDone => tr('settings.027');
String get resetWarning => tr('settings.028');

/// সেটিংস → রিসেট (শুধু পরীক্ষার জন্য) → সব ডাটা মুছুন (ADR-0024, BR-42), as the web's ResetRow.
/// Testing only: shown to the owner while the server allows it.
class ResetTile extends ConsumerStatefulWidget {
  const ResetTile({super.key, required this.onBackup});

  /// An all-time backup taken from the sheet, as ডাটা ব্যাকআপ's onSaved.
  final ValueChanged<String> onBackup;

  @override
  ConsumerState<ResetTile> createState() => _ResetTileState();
}

class _ResetTileState extends ConsumerState<ResetTile> {
  String _done = '';

  Future<void> _open() async {
    setState(() => _done = '');
    final done = await showHisabSheet<bool>(context, builder: (_) => ResetSheet(onBackup: widget.onBackup));
    if (done != true || !mounted) return;
    setState(() => _done = resetDone);
    unawaited(ref.read(hisabControllerProvider.notifier).syncNow());
  }

  @override
  Widget build(BuildContext context) => SettingTile(
        key: const Key('open-reset'),
        icon: Icons.delete_forever_outlined,
        title: tr('settings.029'),
        danger: true,
        onTap: _open,
        below: _done.isEmpty ? null : Text(_done, style: context.hx.label),
      );
}

/// The sheet: the warning, আগে ব্যাকআপ নিন, the word রিসেট, the PIN, and সব মুছে ফেলুন. Pops true when done.
class ResetSheet extends ConsumerStatefulWidget {
  const ResetSheet({super.key, required this.onBackup});
  final ValueChanged<String> onBackup;

  @override
  ConsumerState<ResetSheet> createState() => _ResetSheetState();
}

class _ResetSheetState extends ConsumerState<ResetSheet> {
  final _word = TextEditingController();
  final _pin = TextEditingController();
  bool _busy = false;
  String _note = '', _error = '';

  @override
  void dispose() {
    _word.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _backup() async {
    if (_busy) return;
    setState(() { _busy = true; _note = ''; _error = ''; });
    final result = await takeBackup(ref, null, dhakaToday());
    if (result.error.isEmpty) widget.onBackup(DateTime.now().toUtc().toIso8601String());
    if (mounted) setState(() { _busy = false; _note = result.note; _error = result.error; });
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_word.text.trim() != resetWord) return setState(() => _error = tr('settings.030'));
    if (!ref.read(hisabControllerProvider).online) return setState(() => _error = tr('settings.031'));
    setState(() { _busy = true; _note = ''; _error = ''; });
    try {
      await ref.read(hisabApiProvider).resetShop(pin: pinDigits(_pin.text), confirm: resetWord);
      await ref.read(localStoreProvider).wipeLocal();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.code == 'bad_pin' ? tr('shell.002') : e.code == 'bad_confirm' ? tr('settings.030') : tr('settings.032');
        });
      }
    } catch (_) {
      if (mounted) setState(() { _busy = false; _error = tr('settings.032'); });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          SheetHeader(title: tr('settings.029')),
          Text(resetWarning, style: context.hx.label),
          OutlinedButton(
            key: const Key('reset-backup'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _busy ? null : _backup,
            child: Text(tr('settings.033')),
          ),
          StaffField(label: tr('settings.034'), child: TextField(key: const Key('reset-word'), controller: _word, autocorrect: false)),
          StaffField(
            label: tr('core.032'),
            child: TextField(
              key: const Key('reset-pin'),
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                TextInputFormatter.withFunction((old, next) {
                  final text = pinDigits(next.text);
                  return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
                }),
              ],
            ),
          ),
          if (_note.isNotEmpty) Text(_note, style: context.hx.label),
          FormError(_error),
          FilledButton(
            key: const Key('reset-go'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: context.hx.destructive,
              foregroundColor: context.hx.destructiveForeground,
            ),
            onPressed: _busy ? null : _submit,
            child: Text(tr('settings.035')),
          ),
        ],
      );
}
