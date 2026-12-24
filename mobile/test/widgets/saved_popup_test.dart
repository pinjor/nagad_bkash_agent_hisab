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

  testWidgets('shows as a toast, not a dialog, and leaves the page usable', (t) async {
    await t.pumpWidget(app());
    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await t.tap(find.text('open'));
    await t.pump();
    expect(find.text('হিসাব সেভ হয়েছে'), findsWidgets);
  });
}
