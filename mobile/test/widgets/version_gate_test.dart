import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/update/version_gate.dart';

import '../support/app_harness.dart';
import '../support/fake_http.dart';

Future<Harness> pumpGate(WidgetTester t, {FakeReply? reply, int build = 3}) async {
  final h = Harness();
  h.http.routes['GET /api/app/version'] = reply;
  await t.pumpWidget(ProviderScope(
    overrides: [...h.overrides, buildNumberProvider.overrideWith((ref) async => build)],
    child: const MaterialApp(home: VersionGate(child: Text('app'))),
  ));
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await t.pumpAndSettle();
  return h;
}

FakeReply version(int min, int latest) => FakeReply(200, {
      'android': {'min_build': min, 'latest_build': latest, 'store_url': 'https://play.google.com/x'},
    });

void main() {
  testWidgets('below min blocks', (t) async {
    final h = await pumpGate(t, reply: version(5, 6));
    expect(find.text('নতুন আপডেট আছে'), findsOneWidget);
    expect(find.text('আপডেট করুন'), findsOneWidget);
    expect(find.text('app'), findsNothing);
    await t.runAsync(h.close);
  });

  testWidgets('below latest shows banner', (t) async {
    final h = await pumpGate(t, reply: version(1, 6));
    expect(find.text('app'), findsOneWidget);
    expect(find.text('নতুন আপডেট আছে'), findsOneWidget);
    expect(find.text('আপডেট করুন'), findsOneWidget);
    await t.runAsync(h.close);
  });

  testWidgets('up to date shows only the app', (t) async {
    final h = await pumpGate(t, reply: version(1, 3));
    expect(find.text('app'), findsOneWidget);
    expect(find.text('নতুন আপডেট আছে'), findsNothing);
    await t.runAsync(h.close);
  });

  testWidgets('error does not block', (t) async {
    final h = await pumpGate(t, reply: const FakeReply(500, {'error': 'server'}));
    expect(find.text('app'), findsOneWidget);
    expect(find.text('নতুন আপডেট আছে'), findsNothing);
    await t.runAsync(h.close);
  });

  testWidgets('network failure does not block', (t) async {
    final h = await pumpGate(t);
    expect(find.text('app'), findsOneWidget);
    await t.runAsync(h.close);
  });
}
