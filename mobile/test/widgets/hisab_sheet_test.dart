import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

// The web's .modal-shade (z-index 50) covers the bottom bar (z-index 30), so a sheet
// must sit above the bar: a tap there closes the sheet instead of switching pages.
// Found on the real phone (Plan 3 Task 14).
void main() {
  testWidgets('a sheet covers the bottom bar; tapping the bar only closes the sheet', (t) async {
    await pumpApp(t, location: '/reports');
    await tapOn(t, find.byKey(const Key('report-filter')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('report-from')), findsOneWidget);

    await t.tapAt(t.getCenter(find.byKey(const Key('nav-/people'))));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('report-from')), findsNothing);
    expect(find.text('কার কাছে কত ধার'), findsNothing);
    expect(find.text('দিনের হিসাব দেখুন'), findsOneWidget);
  });
}
