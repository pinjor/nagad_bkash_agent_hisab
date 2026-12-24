import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

void main() {
  testWidgets('pumpApp shows the shell for the seeded owner and refreshes from the fake server', (t) async {
    final h = await pumpApp(t, cache: sampleCache(pockets: {'CASH': 50000}));
    expect(find.byTooltip('মালিক'), findsOneWidget); // the avatar menu names the user
    expect(h.http.calls('GET /api/balances'), greaterThanOrEqualTo(1));
    expect(routerOf(t).state.uri.toString(), '/');
  });

  testWidgets('pumpApp can start on another route as staff', (t) async {
    await pumpApp(t, role: 'employee', location: '/reports');
    expect(find.text('আগের হিসাব'), findsOneWidget);
    expect(routerOf(t).state.uri.path, '/reports');
  });
}
