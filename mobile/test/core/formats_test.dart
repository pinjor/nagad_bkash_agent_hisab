import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/l10n/formats.dart';
import 'package:hisab360/core/l10n/text.dart';

import '../support/fixture.dart';

// Dates, pocket names and stored system text in each language (ADR-0026): the web's cases.
void main() {
  Lang lang(Map<String, dynamic> c) => langFromCode(c['lang'] as String)!;

  group('formatDate (fixture)', () {
    for (final c in fixtureCases('formatDate')) {
      test('${c['lang']} ${c['at']} ${c['style']} → ${c['out']}', () {
        expect(formatDate(lang(c), c['at'] as String, DateStyle.values.byName(c['style'] as String)), c['out']);
      });
    }
  });
  group('dayTitle (fixture)', () {
    for (final c in fixtureCases('dayTitle')) {
      test('${c['lang']} ${c['ymd']} → ${c['out']}', () => expect(dayTitle(lang(c), c['ymd'] as String, c['today'] as String), c['out']));
    }
  });
  group('pocketName (fixture)', () {
    for (final c in fixtureCases('pocketName')) {
      test('${c['lang']} ${c['id']} → ${c['out']}', () => expect(pocketName(lang(c), c['id'] as String, c['stored'] as String), c['out']));
    }
  });
  group('storedText (fixture)', () {
    for (final c in fixtureCases('storedText')) {
      test('${c['lang']} ${c['value']} → ${c['out']}', () => expect(storedText(lang(c), c['value'] as String), c['out']));
    }
  });
}
