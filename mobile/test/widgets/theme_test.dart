import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/theme/hisab_theme.dart';

void main() {
  test('filled buttons use the bundled Bangla font', () {
    final style = hisabTheme().filledButtonTheme.style!.textStyle!.resolve({})!;
    expect(style.fontFamily, 'NotoSansBengali');
    expect(style.fontFamilyFallback, ['HindSiliguri']);
  });

  testWidgets('a filled button label renders in the Bangla font', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: hisabTheme(),
      home: Scaffold(body: FilledButton(onPressed: () {}, child: const Text('নতুন হিসাব'))),
    ));
    final text = t.widget<RichText>(find.descendant(of: find.byType(FilledButton), matching: find.byType(RichText)));
    expect(text.text.style!.fontFamily, 'NotoSansBengali');
  });
}
