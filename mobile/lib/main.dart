import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/db/database.dart';
import 'core/db/local_store.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase.open();
  // থিম before the first frame (ADR-0025): a phone set to ডার্ক never shows a light screen first.
  var theme = 'light';
  try {
    theme = (await LocalStore(db).settings()).theme;
  } catch (_) {
    // The app still opens; the controller reads settings again and the error surfaces there.
  }
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db), bootThemeProvider.overrideWithValue(theme)],
    child: const HisabApp(),
  ));
}
