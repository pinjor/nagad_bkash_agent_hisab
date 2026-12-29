import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/db/local_store.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/core/providers.dart';
import 'package:hisab360/core/widgets/hisab_sheet.dart';
import 'package:hisab360/features/settings/settings_parts.dart' show LangSwitch;
import 'package:hisab360/features/shell/app_shell.dart';

import '../support/fake_http.dart';
import '../support/screen_harness.dart';

// সেটিংস → ভাষা: three choices, saved on the account (ADR-0026).
void main() {
  String home(WidgetTester t) => t.element(find.byType(AppShell)).t('nav.home');

  testWidgets('ভাষা shows বাংলা, বাংলা (ইংরেজি সংখ্যা) and English; বাংলা is chosen', (t) async {
    await pumpApp(t, location: '/settings');
    expect(find.text('ভাষা'), findsOneWidget);
    for (final label in ['বাংলা', 'বাংলা (ইংরেজি সংখ্যা)', 'English']) {
      expect(find.descendant(of: find.byType(LangSwitch), matching: find.text(label)), findsOneWidget, reason: label);
    }
    expect(t.widget<LangSwitch>(find.byType(LangSwitch)).value, Lang.bn);
  });

  testWidgets('a phone with English digits and an account that never chose shows বাংলা (ইংরেজি সংখ্যা)', (t) async {
    await pumpApp(t, location: '/settings', lang: null, digits: Digits.en);
    expect(t.widget<LangSwitch>(find.byType(LangSwitch)).value, Lang.bnEn);
  });

  testWidgets('tapping English switches the texts at once, saves and sends it; বাংলা brings them back', (t) async {
    final h = await pumpApp(t, location: '/settings');
    h.http.routes['POST /api/me/lang'] = const FakeReply(200, {'lang': 'en'});
    expect(home(t), 'হোম');
    await tapOn(t, find.text('English'));
    await t.pump();
    expect(home(t), 'Home');
    await settle(t);
    final saved = await t.runAsync(() => LocalStore(h.db).settings());
    expect([saved!.lang, saved.digits], ['en', 'en']);
    expect(h.http.calls('POST /api/me/lang'), 1);
    await tapOn(t, find.text('বাংলা'));
    await t.pump();
    expect(home(t), 'হোম');
    await settle(t);
  });

  testWidgets('an open sheet switches language', (t) async {
    await pumpApp(t);
    final context = t.element(find.byType(AppShell));
    unawaited(showHisabSheet<void>(context, builder: (c) => Text(c.t('nav.home'), key: const Key('probe'))));
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const Key('probe'))).data, 'হোম');
    unawaited(ProviderScope.containerOf(context).read(hisabControllerProvider.notifier).setLang(Lang.en));
    await t.pump();
    expect(t.widget<Text>(find.byKey(const Key('probe'))).data, 'Home');
    await settle(t);
  });

  testWidgets('an account saved as English opens in English', (t) async {
    await pumpApp(t, lang: 'en');
    expect(home(t), 'Home');
  });
}
