import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/widgets/keypad.dart';

/// Hosts a Keypad with its own value, like a screen would.
Widget host({bool pin = false, Digits digits = Digits.en, String start = '', void Function(String)? seen}) {
  var value = start;
  return MaterialApp(
    home: Scaffold(
      body: StatefulBuilder(
        builder: (context, setState) => Column(children: [
          Text('value:$value', key: const Key('value')),
          Keypad(
            value: value,
            pin: pin,
            digits: digits,
            onChanged: (v) {
              setState(() => value = v);
              seen?.call(v);
            },
          ),
        ]),
      ),
    ),
  );
}

String shown(WidgetTester t) => (t.widget<Text>(find.byKey(const Key('value'))).data ?? '').substring(6);

void main() {
  testWidgets('typing 1,2,3 gives "123"', (t) async {
    await t.pumpWidget(host());
    for (final k in ['1', '2', '3']) {
      await t.tap(find.text(k));
      await t.pump();
    }
    expect(shown(t), '123');
  });

  testWidgets('pin mode stops at 4 digits and shows no quick-add', (t) async {
    await t.pumpWidget(host(pin: true));
    for (final k in ['1', '2', '3', '4', '5']) {
      await t.tap(find.text(k));
      await t.pump();
    }
    expect(shown(t), '1234');
    expect(find.text('500'), findsNothing);
  });

  testWidgets('amount mode stops at 10 digits', (t) async {
    await t.pumpWidget(host(start: '9999999999'));
    await t.tap(find.text('1'));
    await t.pump();
    expect(shown(t), '9999999999');
  });

  testWidgets('+৫০০ on "100" gives "600"', (t) async {
    await t.pumpWidget(host(digits: Digits.bn, start: '100'));
    await t.tap(find.text('৫০০'));
    await t.pump();
    expect(shown(t), '600');
  });

  testWidgets('quick-add is capped at 9999999999', (t) async {
    await t.pumpWidget(host(start: '9999999000'));
    await t.tap(find.text('5,000'));
    await t.pump();
    expect(shown(t), '9999999999');
  });

  testWidgets('C clears', (t) async {
    await t.pumpWidget(host(start: '42'));
    await t.tap(find.text('C'));
    await t.pump();
    expect(shown(t), '');
  });

  testWidgets('⌫ deletes one', (t) async {
    await t.pumpWidget(host(start: '42'));
    await t.tap(find.bySemanticsLabel('একটি মুছুন'));
    await t.pump();
    expect(shown(t), '4');
  });

  testWidgets('digits bn shows ১', (t) async {
    await t.pumpWidget(host(digits: Digits.bn));
    expect(find.text('১'), findsOneWidget);
    expect(find.text('০'), findsOneWidget);
    await t.tap(find.text('১'));
    await t.pump();
    expect(shown(t), '1');
  });
}
