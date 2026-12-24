import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/money.dart';

import '../support/fixture.dart';

void main() {
  final now = DateTime.parse(loadFixture()['now'] as String);

  group('toPaisa (fixture)', () {
    for (final c in fixtureCases('toPaisa')) {
      test('"${c['in']}"', () {
        if (c['error'] == true) {
          expect(() => toPaisa(c['in'] as String), throwsFormatException);
        } else {
          expect(toPaisa(c['in'] as String), c['out']);
        }
      });
    }
  });

  test('toPaisa error message is the web copy', () {
    expect(
      () => toPaisa('abc'),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', 'সঠিক টাকা লিখুন')),
    );
  });

  group('taka (fixture)', () {
    for (final c in fixtureCases('taka')) {
      test('${c['paisa']} ${c['digits']}', () {
        final digits = c['digits'] == 'en' ? Digits.en : Digits.bn;
        expect(taka(c['paisa'] as int, digits), c['out']);
      });
    }
  });

  group('phoneOk (fixture)', () {
    for (final c in fixtureCases('phoneOk')) {
      test('"${c['in']}"', () => expect(phoneOk(c['in'] as String), c['out']));
    }
  });

  test('phoneDigits keeps at most 11 digits', () {
    expect(phoneDigits('০১৭১১১১১১১১৯৯'), '01711111111');
  });

  group('matchesQuery (fixture)', () {
    for (final c in fixtureCases('matchesQuery')) {
      test('"${c['query']}" in ${c['parts']}', () {
        expect(matchesQuery(c['query'] as String, (c['parts'] as List).cast<Object?>()), c['out']);
      });
    }
  });

  group('inDhakaWindow (fixture, now = ${now.toIso8601String()})', () {
    for (final c in fixtureCases('inDhakaWindow')) {
      test('${c['at']} in "${c['range']}"', () {
        expect(inDhakaWindow(DateTime.parse(c['at'] as String), c['range'] as String, now: now), c['out']);
      });
    }
  });

  group('inDateSpan (fixture)', () {
    for (final c in fixtureCases('inDateSpan')) {
      test('${c['at']} in ${c['from']}..${c['to']}', () {
        expect(inDateSpan(DateTime.parse(c['at'] as String), c['from'] as String, c['to'] as String), c['out']);
      });
    }
  });

  test('dhakaToday rolls over at 18:00 UTC', () {
    expect(dhakaToday(now: DateTime.utc(2026, 12, 23, 18, 30)), '2026-12-24');
    expect(dhakaToday(now: DateTime.utc(2026, 12, 23, 17, 59)), '2026-12-23');
  });

  test('inDateSpan uses the Dhaka day and open ends', () {
    final at = DateTime.utc(2026, 12, 23, 19); // 01:00 on the 24th in Dhaka
    expect(inDateSpan(at, '', ''), isTrue);
    expect(inDateSpan(at, '2026-12-24', '2026-12-24'), isTrue);
    expect(inDateSpan(at, '', '2026-12-23'), isFalse);
    expect(inDateSpan(at, '2026-12-25', ''), isFalse);
  });

  test('formatNumber: negatives, fractions, small numbers', () {
    expect(formatNumber(-5000, Digits.bn), '-৫,০০০');
    expect(formatNumber(0.05, Digits.en), '0.05');
    expect(formatNumber(999, Digits.en), '999');
    expect(formatNumber(1000.1, Digits.en), '1,000.1');
  });
}
