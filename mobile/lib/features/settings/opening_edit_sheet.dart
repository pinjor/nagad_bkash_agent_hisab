import '../../core/l10n/text.dart';
import '../../core/l10n/formats.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/owner_edit.dart';
import '../../core/owner_run.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/pocket_mark.dart';
import '../../core/theme/hisab_palette.dart';

String _typed(int paisa) => paisa % 100 == 0 ? '${paisa ~/ 100}' : (paisa / 100).toStringAsFixed(2);

/// শুরুর হিসাব এডিট (ADR-0019), as the web's OpeningEdit: each pocket's opening amount (≥ 0).
/// Only the pockets that changed are sent. Pops true when saved.
class OpeningEditSheet extends ConsumerStatefulWidget {
  const OpeningEditSheet({super.key});

  @override
  ConsumerState<OpeningEditSheet> createState() => _OpeningEditSheetState();
}

class _OpeningEditSheetState extends ConsumerState<OpeningEditSheet> {
  final _fields = {for (final p in seedPockets) p.id: TextEditingController()};
  Map<String, int>? _was;
  bool _missing = false, _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    if (!ref.read(hisabControllerProvider).online) return setState(() => _error = ownerOffline);
    try {
      final opening = await ref.read(hisabApiProvider).opening();
      if (!mounted) return;
      if (opening.id == null) return setState(() => _missing = true);
      for (final p in seedPockets) {
        _fields[p.id]!.text = _typed(opening.pockets[p.id] ?? 0);
      }
      setState(() => _was = opening.pockets);
    } catch (_) {
      if (mounted) setState(() => _error = tr('settings.007'));
    }
  }

  Future<void> _save() async {
    final was = _was;
    if (was == null || _busy) return;
    final changed = <String, int>{};
    for (final p in seedPockets) {
      final text = _fields[p.id]!.text.trim();
      final paisa = tryPaisa(text.isEmpty ? '0' : text);
      if (paisa == null) return setState(() => _error = tr('core.008'));
      if (paisa != (was[p.id] ?? 0)) changed[p.id] = paisa;
    }
    if (changed.isEmpty) return Navigator.of(context).pop(false);
    setState(() { _busy = true; _error = ''; });
    final why = await ownerRun(ref, () => ref.read(hisabApiProvider).editOpening(changed));
    if (!mounted) return;
    setState(() { _busy = false; _error = why; });
    if (why.isEmpty) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      SheetHeader(title: tr('settings.008')),
      if (_missing) Text(tr('core.019'), style: context.hx.label),
      if (_was != null) ...[
        Text(tr('settings.009'), style: context.hx.label),
        for (final p in seedPockets)
          Row(spacing: 10, children: [
            PocketMark(pocketId: p.id, size: 24),
            Expanded(child: Text(pocketName(currentLang, p.id, p.nameBn), style: context.hx.bodyStrong)),
            SizedBox(
              width: 140,
              child: TextField(
                key: Key('opening-${p.id}'),
                controller: _fields[p.id],
                textAlign: TextAlign.end,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(prefixText: '৳ '),
              ),
            ),
          ]),
        FilledButton(
          key: const Key('opening-save'),
          onPressed: _busy ? null : _save,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(tr('core.021')),
        ),
      ],
      FormError(_error),
    ],
  );
}
