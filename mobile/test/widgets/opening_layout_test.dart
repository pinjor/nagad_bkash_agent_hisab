import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/widgets/keypad.dart';

import '../support/screen_harness.dart';

// শুরুর হিসাব on one screen: the chosen pocket big, every pocket in a grid, পরবর্তী পকেট (2026-12-29 design).
final _sheet = find.byKey(const Key('opening-sheet'));
final _figure = find.byKey(const Key('opening-figure'));
Finder _in(Finder of, String text) => find.descendant(of: of, matching: find.text(text));
Finder _chip(String id) => find.byKey(Key('opening-$id'));
Finder _quick(String label) => find.descendant(of: find.byType(Keypad), matching: find.text(label));

Future<void> _open(WidgetTester t, {Size size = const Size(393, 851), String? lang}) async {
  await pumpApp(t, configured: false, cache: sampleCache(configured: false), size: size, lang: lang);
  await tapOn(t, find.text(lang == 'en' ? 'Opening balance' : 'শুরুর হিসাব'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('the chosen pocket shows big, and every pocket shows its amount in the grid', (t) async {
    await _open(t);
    expect(_in(_figure, 'হাতে নগদ'), findsOneWidget);
    await t.tap(_quick('৫০০'));
    await t.pump();
    expect(_in(_figure, '৫০০'), findsOneWidget);
    expect(_in(_chip('CASH'), '৳ ৫০০'), findsOneWidget);
    for (final id in ['BKASH', 'NAGAD', 'ROCKET', 'FLEXI', 'PHARMA', 'MOBILE']) {
      expect(_in(_chip(id), '৳ ০'), findsOneWidget, reason: id);
    }
  });

  testWidgets('পরবর্তী পকেট moves to the next pocket and is gone on the last one', (t) async {
    await _open(t);
    final next = find.byKey(const Key('opening-next'));
    expect(_in(next, 'পরবর্তী পকেট'), findsOneWidget);
    await t.tap(next);
    await t.pump();
    expect(_in(_figure, 'বিকাশ'), findsOneWidget);
    await t.tap(_quick('১,০০০'));
    await t.pump();
    expect(_in(_chip('BKASH'), '৳ ১,০০০'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await t.tap(next);
      await t.pump();
    }
    expect(_in(_figure, 'মোবাইল'), findsOneWidget);
    expect(next, findsNothing);
  });

  testWidgets('the three quick amounts share one row', (t) async {
    await _open(t);
    final ys = [for (final l in ['৫০০', '১,০০০', '৫,০০০']) t.getCenter(_quick(l)).dy];
    expect(ys.toSet(), hasLength(1));
  });

  testWidgets('সেভ করুন is on screen without scrolling', (t) async {
    await _open(t);
    final save = find.descendant(of: _sheet, matching: find.text('সেভ করুন'));
    expect(t.getRect(save).bottom, lessThanOrEqualTo(851));
    expect(t.getRect(_in(_sheet, 'শুরুর হিসাব')).top, greaterThanOrEqualTo(0));
  });

  testWidgets('no overflow at 320 wide in English', (t) async {
    await _open(t, size: const Size(320, 640), lang: 'en');
    expect(_in(_chip('FLEXI'), 'Flexiload'), findsOneWidget);
    expect(_in(find.byKey(const Key('opening-next')), 'Next pocket'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
