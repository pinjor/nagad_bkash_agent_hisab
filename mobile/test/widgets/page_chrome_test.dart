import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/features/shell/page_chrome.dart';

Widget host(ProviderContainer c, Widget child) =>
    UncontrolledProviderScope(container: c, child: MaterialApp(home: Scaffold(body: child)));

void main() {
  testWidgets('PageChrome sets title and back, clears them on dispose', (t) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    var backs = 0;
    await t.pumpWidget(host(c, PageChrome(title: 'করিম', onBack: () => backs++, child: const Text('detail'))));
    await t.pump();
    expect(c.read(pageTitleProvider), 'করিম');
    c.read(pageBackProvider)!();
    expect(backs, 1);

    await t.pumpWidget(host(c, const Text('list')));
    await t.pump();
    expect(c.read(pageTitleProvider), '');
    expect(c.read(pageBackProvider), isNull);
  });

  testWidgets('PageChrome publishes its note and clears it on dispose', (t) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await t.pumpWidget(host(c, PageChrome(title: 'করিম', note: 'গ্রাহকের তথ্যসহ হিসাব', onBack: () {}, child: const SizedBox())));
    await t.pump();
    expect(c.read(pageNoteProvider), 'গ্রাহকের তথ্যসহ হিসাব');
    await t.pumpWidget(host(c, const Text('list')));
    await t.pump();
    expect(c.read(pageNoteProvider), '');
  });

  testWidgets('changing onBack replaces the handler', (t) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final calls = <String>[];
    await t.pumpWidget(host(c, PageChrome(onBack: () => calls.add('a'), child: const SizedBox())));
    await t.pump();
    await t.pumpWidget(host(c, PageChrome(onBack: () => calls.add('b'), child: const SizedBox())));
    await t.pump();
    c.read(pageBackProvider)!();
    expect(calls, ['b']);
    expect(c.read(pageTitleProvider), '');

    await t.pumpWidget(host(c, const PageChrome(child: SizedBox())));
    await t.pump();
    expect(c.read(pageBackProvider), isNull);
  });

  testWidgets('a detail replacing another keeps the new title', (t) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await t.pumpWidget(host(c, PageChrome(key: const ValueKey('a'), title: 'করিম', onBack: () {}, child: const SizedBox())));
    await t.pump();
    await t.pumpWidget(host(c, PageChrome(key: const ValueKey('b'), title: 'রহিম', onBack: () {}, child: const SizedBox())));
    await t.pump();
    expect(c.read(pageTitleProvider), 'রহিম');
    expect(c.read(pageBackProvider), isNotNull);
  });
}
