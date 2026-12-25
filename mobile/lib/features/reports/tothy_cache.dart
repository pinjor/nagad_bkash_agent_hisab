import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../../core/api/models.dart';
import '../../core/db/database.dart';
import '../../core/db/local_store.dart';

// The last fetched তথ্য list, kept in settings.info_json for offline use (spec: Screens).

Future<List<InfoRecord>> loadInfoCache(LocalStore store) async {
  final raw = (await store.settings()).infoJson;
  if (raw == null || raw.isEmpty) return const [];
  try {
    return [for (final r in (jsonDecode(raw) as List).cast<Map<String, dynamic>>()) InfoRecord.fromJson(r)];
  } on FormatException {
    return const [];
  }
}

Future<void> saveInfoCache(LocalStore store, List<InfoRecord> records) =>
    store.updateSettings(SettingsCompanion(infoJson: Value(jsonEncode([for (final r in records) r.toJson()]))));

/// The newest cached record of [phone], for autofill when offline.
InfoRecord? latestFor(List<InfoRecord> records, String phone) {
  InfoRecord? best;
  for (final r in records) {
    if (r.phone == phone && (best == null || r.createdAt > best.createdAt)) best = r;
  }
  return best;
}
