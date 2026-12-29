import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/db/database.dart';
import 'core/db/local_store.dart';
import 'core/l10n/text.dart';
import 'core/money.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase.open();
  // থিম before the first frame (ADR-0025): a phone set to ডার্ক never shows a light screen first.
  var theme = 'light';
  var lang = Lang.bn;
  try {
    final settings = await LocalStore(db).settings();
    theme = settings.theme;
    // ভাষা too (ADR-0026), so an English account never shows a Bangla screen first.
    lang = langOf(settings.lang, settings.digits == 'en' ? Digits.en : Digits.bn);
  } catch (_) {
    // The app still opens; the controller reads settings again and the error surfaces there.
  }
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db), bootThemeProvider.overrideWithValue(theme),
      bootLangProvider.overrideWithValue(lang),
    ],
    child: const HisabApp(),
  ));
}
