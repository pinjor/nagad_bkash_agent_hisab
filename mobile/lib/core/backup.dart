import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'dates.dart';

// The owner's backup file (ADR-0020, BR-41), as the web's foundations/backup.ts.
const backupOffline = 'ব্যাকআপ নিতে ইন্টারনেট লাগবে';
const backupFailed = 'ব্যাকআপ নেওয়া যায়নি';
const backupDone = 'ব্যাকআপ ফাইল তৈরি হয়েছে';
const backupPending = 'এই ফোনের কিছু হিসাব এখনো পাঠানো হয়নি, সেগুলো এই ফাইলে নেই';

/// The সেটিংস subtitle.
String backupNote(String? last) => last == null || last.isEmpty ? 'এখনো ব্যাকআপ নেওয়া হয়নি' : 'শেষ ব্যাকআপ: ${bnStamp(last)}';

/// The home reminder: `never`, `old` (more than 7 days), or null.
String? backupDue(String? last, {DateTime? now}) {
  if (last == null || last.isEmpty) return 'never';
  final at = DateTime.tryParse(last);
  if (at == null) return 'never';
  return (now ?? DateTime.now()).difference(at) > const Duration(days: 7) ? 'old' : null;
}

typedef BackupShare = Future<void> Function(String name, Uint8List bytes);

/// Writes the file to the app's temporary folder and opens Android's share sheet, so the
/// owner saves it to Files, Drive or WhatsApp. Tests override this.
final backupShareProvider = Provider<BackupShare>((ref) => (name, bytes) async {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, name));
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')], fileNameOverrides: [name]));
    });
