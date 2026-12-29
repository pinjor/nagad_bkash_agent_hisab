import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/backup.dart';
import '../../core/providers.dart';
import '../../core/ui/tokens.dart';
import '../../core/theme/hisab_palette.dart';

/// Home, owner only (ADR-0020), as the web's BackupReminder: a nudge when the backup file
/// was never taken or is over 7 days old.
class BackupReminder extends ConsumerStatefulWidget {
  const BackupReminder({super.key});

  @override
  ConsumerState<BackupReminder> createState() => _BackupReminderState();
}

class _BackupReminderState extends ConsumerState<BackupReminder> {
  String? _due;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final s = ref.read(hisabControllerProvider);
    if (s.role != 'admin' || !s.online) return;
    try {
      final me = await ref.read(hisabApiProvider).me();
      if (mounted) setState(() => _due = backupDue(me.lastExportAt));
    } catch (_) {/* offline or a server error: no nudge */}
  }

  @override
  Widget build(BuildContext context) {
    if (_due == null || ref.watch(hisabControllerProvider).role != 'admin') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Hx.s3),
      child: Material(
        color: context.hx.reminder,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
          child: Row(children: [
            const Icon(Icons.backup_outlined, size: 22),
            const SizedBox(width: 10),
            Expanded(child: Text(_due == 'never' ? 'এখনো ডাটা ব্যাকআপ নেওয়া হয়নি' : '৭ দিনের বেশি ডাটা ব্যাকআপ নেওয়া হয়নি', style: context.hx.bodyStrong)),
            TextButton(onPressed: () => context.go('/settings'), child: const Text('ব্যাকআপ নিন')),
          ]),
        ),
      ),
    );
  }
}
