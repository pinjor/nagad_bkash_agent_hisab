import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/widgets/taka_field.dart';

// The web wraps the ৳ sign and the input in one <label class="send-figure">, so a tap
// anywhere on the figure focuses the amount. Found on the real phone (Plan 3 Task 14).
Future<TextEditingController> pumpField(WidgetTester t) async {
  final controller = TextEditingController();
  addTearDown(controller.dispose);
  await t.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: TakaField(controller: controller, fieldKey: const Key('amount')),
      ),
    ),
  ));
  return controller;
}

bool amountFocused(WidgetTester t) => t
    .state<EditableTextState>(find.descendant(of: find.byKey(const Key('amount')), matching: find.byType(EditableText)))
    .widget
    .focusNode
    .hasFocus;

void main() {
  testWidgets('tapping the ৳ sign focuses the amount', (t) async {
    await pumpField(t);
    expect(amountFocused(t), isFalse);
    await t.tap(find.text('৳'));
    await t.pump();
    expect(amountFocused(t), isTrue);
  });

  testWidgets('tapping the empty space beside the figure focuses the amount', (t) async {
    await pumpField(t);
    final sign = t.getRect(find.text('৳'));
    await t.tapAt(Offset(sign.left - 60, sign.center.dy));
    await t.pump();
    expect(amountFocused(t), isTrue);
  });

  testWidgets('typing still fills the controller', (t) async {
    final controller = await pumpField(t);
    await t.enterText(find.byKey(const Key('amount')), '123');
    expect(controller.text, '123');
  });

  group('a shorter figure (2026-12-29)', () {
    testWidgets('the figure block is under 80 tall', (t) async {
      await pumpField(t);
      final figure = find.ancestor(of: find.text('৳'), matching: find.byType(GestureDetector)).first;
      expect(t.getSize(figure).height, lessThan(80));
    });
  });
}
