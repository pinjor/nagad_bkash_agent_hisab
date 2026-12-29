/// Dates shown the way the web shows them with `toLocale*('bn-BD', {timeZone: 'Asia/Dhaka'})`.
/// These always use Bangla digits, whatever the digit setting (the web does the same).
/// Reference output: Node 26 / ICU 78.
library;

const _digits = '০১২৩৪৫৬৭৮৯';
const _short = ['জানু', 'ফেব', 'মার্চ', 'এপ্রি', 'মে', 'জুন', 'জুল', 'আগ', 'সেপ', 'অক্টো', 'নভে', 'ডিসে'];
const _long = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর',
];

String _bn(Object value) => '$value'.split('').map((c) {
      final d = c.codeUnitAt(0) - 48;
      return d >= 0 && d <= 9 ? _digits[d] : c;
    }).join();

/// The wall-clock time in Dhaka (UTC+6, no daylight saving), as a UTC DateTime.
DateTime _dhaka(DateTime at) => at.toUtc().add(const Duration(hours: 6));

String _clock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${_bn(h)}:${_bn(d.minute.toString().padLeft(2, '0'))} ${d.hour < 12 ? 'AM' : 'PM'}';
}

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parseYmd(String ymd) {
  final p = ymd.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

/// Day, short month and time: `২৪ ডিসে, ১০:৩০ AM` (People.tsx / Employees.tsx `stamp`).
/// '' for a missing or bad time, so one bad row can't break a screen.
String bnStamp(String iso) {
  final at = DateTime.tryParse(iso);
  if (at == null) return '';
  final d = _dhaka(at);
  return '${_bn(d.day)} ${_short[d.month - 1]}, ${_clock(d)}';
}

/// Day, long month and time: `২৪ ডিসেম্বর এ ১০:৩০ AM` (LineDetail.tsx `when`, the change history).
String bnLongStamp(String iso) {
  final at = DateTime.tryParse(iso);
  if (at == null) return '';
  final d = _dhaka(at);
  return '${_bn(d.day)} ${_long[d.month - 1]} এ ${_clock(d)}';
}

/// Time only: `১০:৩০ AM` (Reports.tsx `stamp`).
String bnTime(String iso) {
  final at = DateTime.tryParse(iso);
  return at == null ? '' : _clock(_dhaka(at));
}

/// A report day's title: `২৪ ডিসেম্বর, ২০২৬` (Reports.tsx `dayTitle`).
String bnDayTitle(String ymd) {
  final d = _parseYmd(ymd);
  return '${_bn(d.day)} ${_long[d.month - 1]}, ${_bn(d.year)}';
}

/// Tomorrow in Dhaka as `YYYY-MM-DD` (People.tsx `nextDhakaDay`).
String nextDhakaDay({DateTime? now}) {
  final d = _dhaka(now ?? DateTime.now());
  return _ymd(DateTime.utc(d.year, d.month, d.day + 1));
}

/// [ymd] minus [days] days (Reports.tsx `shiftDate`).
String daysBefore(String ymd, int days) {
  final d = _parseYmd(ymd);
  return _ymd(DateTime.utc(d.year, d.month, d.day - days));
}

/// Milliseconds of `${ymd}T18:00:00+06:00`, the loan due time (People.tsx `dueStamp`).
int dueStamp(String ymd) => _parseYmd(ymd).add(const Duration(hours: 12)).millisecondsSinceEpoch;

/// A `YYYY-MM-DD` day as the web's date input shows it (`MM/DD/YYYY`).
String dateInputText(String ymd) =>
    ymd.length == 10 ? '${ymd.substring(5, 7)}/${ymd.substring(8, 10)}/${ymd.substring(0, 4)}' : 'mm/dd/yyyy';
