import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_http.dart';
import '../support/screen_harness.dart';

const _pull = Key('pull-refresh');

/// Drags the page down from near its top, as a finger would, and lets the refresh finish.
Future<void> pullDown(WidgetTester t) async {
  final box = t.getRect(find.byKey(_pull).first);
  await t.flingFrom(Offset(box.center.dx, box.top + 40), const Offset(0, 500), 1500);
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  await settle(t);
  await t.pump(const Duration(seconds: 1));
  await settle(t);
}

void main() {
  testWidgets('হোম: pulling down syncs and fetches the server copy again', (t) async {
    final h = await pumpApp(t, location: '/');
    final before = h.http.calls('GET /api/balances');
    await pullDown(t);
    expect(h.http.calls('GET /api/balances'), greaterThan(before));
    expect(find.byType(RefreshProgressIndicator), findsNothing, reason: 'the spinner goes away');
  });

  testWidgets('খাতা: pulling down fetches people and loans again', (t) async {
    final h = await pumpApp(t, location: '/people');
    final before = h.http.calls('GET /api/people');
    await pullDown(t);
    expect(h.http.calls('GET /api/people'), greaterThan(before));
  });

  testWidgets('রিপোর্ট হিসাব: pulling down fetches the days again', (t) async {
    final h = await pumpApp(t, location: '/reports');
    final before = h.http.calls('GET /api/reports/days');
    await pullDown(t);
    expect(h.http.calls('GET /api/reports/days'), greaterThan(before));
  });

  testWidgets('রিপোর্ট তথ্য: pulling down fetches the তথ্য list again', (t) async {
    final h = await pumpApp(t, location: '/reports');
    h.http.routes['GET /api/info'] = const FakeReply(200, {'from': 'a', 'to': 'b', 'records': []});
    await tapOn(t, find.text('তথ্য'));
    await settle(t);
    final before = h.http.calls('GET /api/info');
    await pullDown(t);
    expect(h.http.calls('GET /api/info'), greaterThan(before));
  });

  testWidgets('সেটিংস: pulling down loads the profile again', (t) async {
    final h = await pumpApp(t, location: '/settings');
    final before = h.http.calls('GET /api/me');
    await pullDown(t);
    expect(h.http.calls('GET /api/me'), greaterThan(before));
  });

  testWidgets('কর্মচারী: pulling down loads the staff list again', (t) async {
    final h = await pumpApp(t, location: '/employees');
    final before = h.http.calls('GET /api/employees');
    await pullDown(t);
    expect(h.http.calls('GET /api/employees'), greaterThan(before));
  });

  testWidgets('offline, pulling down makes no request and the spinner ends', (t) async {
    final h = await pumpApp(t, location: '/', online: false);
    final before = h.http.requests.length;
    await pullDown(t);
    expect(h.http.requests.length, before);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });

  testWidgets('নতুন হিসাব has no pull to refresh (it is a form)', (t) async {
    await pumpApp(t, location: '/entry');
    expect(find.byKey(_pull), findsNothing);
  });
}
