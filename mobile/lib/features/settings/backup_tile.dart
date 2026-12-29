import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backup.dart';
import '../../core/dates.dart' show daysBefore;
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/finder.dart' show DateBox;
import '../../core/widgets/hisab_sheet.dart';
import 'settings_parts.dart';
import '../../core/theme/hisab_palette.dart';

/// One backup download (web `downloadBackup`): syncs first, then hands the server's .xlsx to the share sheet.
/// [range] null is the all-time file. Shared by ডাটা ব্যাকআপ and the reset sheet's আগে ব্যাকআপ নিন.
Future<({String note, String error})> takeBackup(WidgetRef ref, BackupRange? range, String today) async {
  try {
    if (!ref.read(hisabControllerProvider).online) return (note: '', error: backupOffline);
    await ref.read(hisabControllerProvider.notifier).syncNow();
    final waiting = await ref.read(localStoreProvider).countPending() > 0;
    final bytes = await ref.read(hisabApiProvider).exportFile(from: range?.from, to: range?.to);
    await ref.read(backupShareProvider)(backupFileName(range, today), bytes);
    return (note: waiting ? backupPending : backupDone, error: '');
  } catch (_) {
    return (note: '', error: backupFailed);
  }
}

List<(String, String)> get _choices => [('all', tr('settings.001')), ('7', tr('khata.028')), ('30', tr('settings.002')), ('pick', tr('settings.003'))];

/// সেটিংস → ডাটা ব্যাকআপ (admins, ADR-0020), as the web's BackupRow: when it was last taken, the
/// period (ADR-0023), and ডাউনলোড করুন, which syncs first and hands the server's .xlsx to the share sheet.
/// Only an all-time file reaches [onSaved].
class BackupTile extends ConsumerStatefulWidget {
  const BackupTile({super.key, required this.last, required this.onSaved});
  final String? last;
  final ValueChanged<String> onSaved;

  @override
  ConsumerState<BackupTile> createState() => _BackupTileState();
}

class _BackupTileState extends ConsumerState<BackupTile> {
  bool _busy = false;
  String _note = '', _error = '', _choice = 'all';
  late String _from = daysBefore(dhakaToday(), 6), _to = dhakaToday();

  Future<void> _download() async {
    if (_busy) return;
    final today = dhakaToday();
    final BackupRange? range;
    try {
      range = backupWindow(_choice, today, pick: (from: _from, to: _to));
    } on String catch (bad) {
      setState(() { _note = ''; _error = bad; });
      return;
    }
    setState(() { _busy = true; _note = ''; _error = ''; });
    final result = await takeBackup(ref, range, today);
    if (range == null && result.error.isEmpty) widget.onSaved(DateTime.now().toUtc().toIso8601String());
    if (mounted) setState(() { _busy = false; _note = result.note; _error = result.error; });
  }

  @override
  Widget build(BuildContext context) => SettingTile(
    icon: Icons.backup_outlined,
    title: tr('settings.004'),
    subtitle: backupNote(widget.last),
    below: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (value, label) in _choices)
          ChoiceChip(
            key: Key('backup-$value'),
            label: Text(label),
            selected: _choice == value,
            onSelected: (_) => setState(() { _choice = value; _error = ''; }),
          ),
      ]),
      if (_choice == 'pick')
        Row(spacing: 8, children: [
          Expanded(child: DateBox(label: tr('khata.030'), ymd: _from, onChanged: (v) => setState(() => _from = v))),
          Expanded(child: DateBox(label: tr('khata.031'), ymd: _to, onChanged: (v) => setState(() => _to = v))),
        ]),
      OutlinedButton.icon(
        key: const Key('backup-download'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _busy ? null : _download,
        icon: const Icon(Icons.download_rounded, size: 20),
        label: Text(_busy ? tr('settings.005') : tr('settings.006')),
      ),
      if (_error.isNotEmpty) FormError(_error),
      if (_note.isNotEmpty) Text(_note, style: context.hx.label),
    ]),
  );
}
