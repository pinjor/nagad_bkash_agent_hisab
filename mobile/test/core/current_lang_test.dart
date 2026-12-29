import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/l10n/text.dart';

// The current person's language for every screen (ADR-0026).
class _Probe extends StatelessWidget {
  const _Probe();
  @override
  Widget build(BuildContext context) => Text(tr('nav.home'), textDirection: TextDirection.ltr);
}

void main() {
  tearDown(() => currentLang = Lang.bn);

  test('tr follows the current language, numbers included', () {
    expect(tr('nav.home'), 'হোম');
    currentLang = Lang.en;
    expect(tr('people.entries', {'count': 2}), '2 entries');
    currentLang = Lang.bn;
    expect(tr('people.entries', {'count': 2}), '২টি এন্ট্রি');
  });

  testWidgets('HisabText rebuilds every widget below it when the language changes, const ones too', (t) async {
    await t.pumpWidget(const HisabText(lang: Lang.bn, child: _Probe()));
    expect(find.text('হোম'), findsOneWidget);
    await t.pumpWidget(const HisabText(lang: Lang.en, child: _Probe()));
    expect(find.text('Home'), findsOneWidget);
    expect(currentLang, Lang.en);
    await t.pumpWidget(const HisabText(lang: Lang.bnEn, child: _Probe()));
    expect(find.text('হোম'), findsOneWidget);
  });
}
