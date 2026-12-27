import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backup.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_sheet.dart';
import 'settings_parts.dart';

/// সেটিংস → ডাটা ব্যাকআপ (owner, ADR-0020), as the web's BackupRow: when it was last taken,
/// and ডাউনলোড করুন, which syncs first and hands the server's .xlsx to the share sheet.
class BackupTile extends ConsumerStatefulWidget {
  const BackupTile({super.key, required this.last, required this.onSaved});
  final String? last;
  final ValueChanged<String> onSaved;

  @override
  ConsumerState<BackupTile> createState() => _BackupTileState();
}

class _BackupTileState extends ConsumerState<BackupTile> {
  bool _busy = false;
  String _note = '', _error = '';

  Future<void> _download() async {
    if (_busy) return;
    setState(() { _busy = true; _note = ''; _error = ''; });
    var note = '', error = '';
    try {
      if (!ref.read(hisabControllerProvider).online) {
        error = backupOffline;
      } else {
        await ref.read(hisabControllerProvider.notifier).syncNow();
        final waiting = await ref.read(localStoreProvider).countPending() > 0;
        final bytes = await ref.read(hisabApiProvider).exportFile();
        await ref.read(backupShareProvider)('hisab-backup-${dhakaToday()}.xlsx', bytes);
        note = waiting ? backupPending : backupDone;
        widget.onSaved(DateTime.now().toUtc().toIso8601String());
      }
    } catch (_) {
      error = backupFailed;
    }
    if (mounted) setState(() { _busy = false; _note = note; _error = error; });
  }

  @override
  Widget build(BuildContext context) => SettingTile(
    icon: Icons.backup_outlined,
    title: 'ডাটা ব্যাকআপ',
    subtitle: backupNote(widget.last),
    below: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
      OutlinedButton.icon(
        key: const Key('backup-download'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _busy ? null : _download,
        icon: const Icon(Icons.download_rounded, size: 20),
        label: Text(_busy ? 'তৈরি হচ্ছে…' : 'ডাউনলোড করুন'),
      ),
      if (_error.isNotEmpty) FormError(_error),
      if (_note.isNotEmpty) Text(_note, style: Hx.label),
    ]),
  );
}
