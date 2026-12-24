import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/dates.dart';

// Expected strings are Node 26 / ICU 78 output of the web's toLocale*('bn-BD') calls.
void main() {
  test('bnStamp matches People.tsx / Employees.tsx stamp', () {
    expect(bnStamp('2026-12-24T04:30:00.000Z'), '২৪ ডিসে, ১০:৩০ AM');
    expect(bnStamp('2026-01-05T18:05:00.000Z'), '৬ জানু, ১২:০৫ AM');
    expect(bnStamp('2026-05-01T06:00:00.000Z'), '১ মে, ১২:০০ PM');
    expect(bnStamp('2026-12-31T23:59:00.000Z'), '১ জানু, ৫:৫৯ AM');
  });

  test('bnStamp and bnTime give empty text for a missing or bad time', () {
    expect(bnStamp(''), '');
    expect(bnStamp('not a date'), '');
    expect(bnTime(''), '');
  });

  test('short months', () {
    const short = ['জানু', 'ফেব', 'মার্চ', 'এপ্রি', 'মে', 'জুন', 'জুল', 'আগ', 'সেপ', 'অক্টো', 'নভে', 'ডিসে'];
    for (var m = 1; m <= 12; m++) {
      final iso = '2026-${m.toString().padLeft(2, '0')}-03T06:00:00.000Z';
      expect(bnStamp(iso), '৩ ${short[m - 1]}, ১২:০০ PM');
    }
  });

  test('bnTime matches Reports.tsx stamp', () {
    expect(bnTime('2026-09-15T17:59:00.000Z'), '১১:৫৯ PM');
    expect(bnTime('2026-12-24T04:30:00.000Z'), '১০:৩০ AM');
  });

  test('bnDayTitle matches Reports.tsx dayTitle, long months', () {
    expect(bnDayTitle('2026-12-24'), '২৪ ডিসেম্বর, ২০২৬');
    const long = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
    for (var m = 1; m <= 12; m++) {
      expect(bnDayTitle('2026-${m.toString().padLeft(2, '0')}-09'), '৯ ${long[m - 1]}, ২০২৬');
    }
  });

  test('nextDhakaDay uses the Dhaka date', () {
    expect(nextDhakaDay(now: DateTime.utc(2026, 12, 24, 18, 30)), '2026-12-26');
    expect(nextDhakaDay(now: DateTime.utc(2026, 12, 24, 10)), '2026-12-25');
    expect(nextDhakaDay(now: DateTime.utc(2026, 12, 31, 12)), '2027-01-01');
  });

  test('daysBefore crosses months and years', () {
    expect(daysBefore('2026-03-01', 1), '2026-02-28');
    expect(daysBefore('2026-01-03', 6), '2025-12-28');
    expect(daysBefore('2026-12-24', 0), '2026-12-24');
  });

  test('dueStamp is 18:00 Dhaka', () {
    expect(dueStamp('2026-12-25'), DateTime.utc(2026, 12, 25, 12).millisecondsSinceEpoch);
  });
}
