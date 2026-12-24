import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/widgets/saved_popup.dart';

Widget app() => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showSavedPopup(context, title: 'হিসাব সেভ হয়েছে', detail: '৳ ৫০০'),
            child: const Text('open'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('closes itself after 2400ms', (t) async {
    await t.pumpWidget(app());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('হিসাব সেভ হয়েছে'), findsOneWidget);
    expect(find.text('৳ ৫০০'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2300));
    expect(find.text('হিসাব সেভ হয়েছে'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpAndSettle();
    expect(find.text('হিসাব সেভ হয়েছে'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('ঠিক আছে closes', (t) async {
    await t.pumpWidget(app());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.text('ঠিক আছে'));
    await t.pumpAndSettle();
    expect(find.text('হিসাব সেভ হয়েছে'), findsNothing);
    // The timer firing later must not pop the home route.
    await t.pump(const Duration(seconds: 3));
    expect(find.text('open'), findsOneWidget);
  });
}
