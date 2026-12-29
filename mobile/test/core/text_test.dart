import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/core/money.dart';

import '../support/fixture.dart';

// One message list for both clients (ADR-0026).
void main() {
  group('text (fixture)', () {
    for (final c in fixtureCases('text')) {
      test('${c['lang']} ${c['key']} ${c['params'] ?? ''} → ${c['out']}', () {
        final params = (c['params'] as Map<String, dynamic>? ?? {}).cast<String, Object>();
        expect(text(langFromCode(c['lang'] as String)!, c['key'] as String, params), c['out']);
      });
    }
  });

  test('an account with no language follows the phone digits', () {
    expect(langOf(null, Digits.en), Lang.bnEn);
    expect(langOf(null, Digits.bn), Lang.bn);
    expect(langOf('en', Digits.bn), Lang.en);
    expect(langOf('bn', Digits.en), Lang.bn);
    expect(langOf('fr', Digits.en), Lang.bnEn);
  });

  test('digits follow the language; codes round-trip', () {
    expect(digitsOf(Lang.bn), Digits.bn);
    expect(digitsOf(Lang.bnEn), Digits.en);
    expect(digitsOf(Lang.en), Digits.en);
    for (final l in Lang.values) {
      expect(langFromCode(l.code), l);
    }
    expect(langFromCode('fr'), isNull);
    expect(langFromCode(null), isNull);
  });
}
