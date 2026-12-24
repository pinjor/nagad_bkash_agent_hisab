import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/theme/hisab_theme.dart';
import 'package:hisab360/core/widgets/finder.dart';

Future<void> _pump(WidgetTester t, Widget child) => t.pumpWidget(MaterialApp(
      theme: hisabTheme(),
      home: Scaffold(body: SizedBox(width: 390, child: child)),
    ));

void main() {
  testWidgets('finder labels render in the Bangla font', (t) async {
    await _pump(t, FinderBar(finding: false, filterOn: true, onSearch: () {}, onFilter: () {}));
    for (final label in ['খুঁজুন', 'ফিল্টার']) {
      final text = t.widget<RichText>(find.descendant(of: find.text(label), matching: find.byType(RichText)));
      expect(text.text.style!.fontFamily, 'NotoSansBengali', reason: label);
    }
  });

  testWidgets('choice chips size to their text', (t) async {
    await _pump(t, ChoiceRow(items: const [('a', 'সব'), ('b', 'আজ')], value: 'a', onChanged: (_) {}));
    expect(t.getSize(find.ancestor(of: find.text('সব'), matching: find.byType(InkWell))).width, lessThan(150));
    expect(t.getTopLeft(find.text('আজ')).dy, t.getTopLeft(find.text('সব')).dy); // same row
  });
}
