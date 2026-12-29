import 'l10n/text.dart';
// Money, digits and Dhaka-date helpers, ported from the web's
// src/features/foundations/money.ts. Outputs must match the web byte for byte;
// test/core/money_test.dart checks them against docs/reference/fixtures/parity-cases.json.

/// Which digits numbers are shown with.
enum Digits { bn, en }

const _bnDigits = '০১২৩৪৫৬৭৮৯';

/// Bangla digits → ASCII digits; everything else is kept.
String normalizeDigits(String value) {
  final out = StringBuffer();
  for (final rune in value.runes) {
    final ch = String.fromCharCode(rune);
    final i = _bnDigits.indexOf(ch);
    out.write(i >= 0 ? '$i' : ch);
  }
  return out.toString();
}

/// Only the digits of a phone, at most 11.
String phoneDigits(String value) {
  final digits = normalizeDigits(value).replaceAll(RegExp(r'\D'), '');
  return digits.length > 11 ? digits.substring(0, 11) : digits;
}

/// A Bangladeshi mobile number: `01` + 9 digits.
bool phoneOk(String value) => RegExp(r'^01\d{9}$').hasMatch(phoneDigits(value));

/// Typed Taka text → integer paisa. Up to 10 whole digits and 2 decimals.
int toPaisa(String value) {
  final normalized = normalizeDigits(value);
  if (!RegExp(r'^\d{1,10}(\.\d{0,2})?$').hasMatch(normalized)) {
    throw FormatException(tr('core.008'));
  }
  final parts = normalized.split('.');
  final fraction = parts.length > 1 ? parts[1] : '';
  return int.parse(parts[0]) * 100 + int.parse(fraction.padRight(2, '0'));
}

/// The web's `(() => { try { return toPaisa(value || '0') } catch { return null } })()`:
/// paisa, 0 for empty text, or null when the text is not valid Taka.
int? tryPaisa(String value) {
  try {
    return toPaisa(value.isEmpty ? '0' : value);
  } on FormatException {
    return null;
  }
}

/// Same output as `Intl.NumberFormat('bn-BD' | 'en-IN', {maximumFractionDigits: 2})`:
/// Indian grouping (3, then 2s), at most 2 decimals with trailing zeros dropped.
String formatNumber(num value, Digits digits) {
  final cents = (value * 100).round();
  final negative = cents < 0;
  final abs = cents.abs();
  final whole = (abs ~/ 100).toString();
  var fraction = (abs % 100).toString().padLeft(2, '0');
  while (fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  final grouped = _indianGroups(whole);
  final text = '${negative ? '-' : ''}$grouped${fraction.isEmpty ? '' : '.$fraction'}';
  return digits == Digits.bn ? _toBangla(text) : text;
}

String _indianGroups(String whole) {
  if (whole.length <= 3) return whole;
  final last3 = whole.substring(whole.length - 3);
  var rest = whole.substring(0, whole.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$last3';
}

String _toBangla(String text) =>
    text.replaceAllMapped(RegExp(r'\d'), (m) => _bnDigits[int.parse(m[0]!)]);

/// `৳ 1,250.5` style amount for integer paisa.
String taka(int paisa, [Digits digits = Digits.bn]) => '৳ ${formatNumber(paisa / 100, digits)}';

DateTime _dhaka(DateTime at) => at.toUtc().add(const Duration(hours: 6));

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The calendar day (yyyy-MM-dd) of [at] in Asia/Dhaka (UTC+6, no DST).
String dhakaDay(DateTime at) => _ymd(_dhaka(at));

/// Today in Asia/Dhaka.
String dhakaToday({DateTime? now}) => dhakaDay(now ?? DateTime.now());

/// Report range filter: '' / 'all' = always; 'today'; '7' (default for others); '30'.
bool inDhakaWindow(DateTime at, String range, {DateTime? now}) {
  if (range.isEmpty || range == 'all') return true;
  final day = dhakaDay(at);
  final today = _dhaka(now ?? DateTime.now());
  final back = range == 'today' ? 0 : range == '30' ? 29 : 6;
  final start = DateTime.utc(today.year, today.month, today.day).subtract(Duration(days: back));
  return day.compareTo(_ymd(start)) >= 0 && day.compareTo(_ymd(today)) <= 0;
}

/// Custom from/to filter on the Dhaka day; empty ends are open.
bool inDateSpan(DateTime at, String from, String to) {
  if (from.isEmpty && to.isEmpty) return true;
  final day = dhakaDay(at);
  if (from.isNotEmpty && day.compareTo(from) < 0) return false;
  if (to.isNotEmpty && day.compareTo(to) > 0) return false;
  return true;
}

/// Case-insensitive search across [parts], with Bangla digits treated as ASCII.
bool matchesQuery(String query, List<Object?> parts) {
  final needle = normalizeDigits(query).trim().toLowerCase();
  if (needle.isEmpty) return true;
  final hay = parts.where((p) => p != null && p != '').map((p) => p is num ? _jsNumber(p) : '$p').join(' ');
  return normalizeDigits(hay).toLowerCase().contains(needle);
}

// JS's String(n): integers print without ".0".
String _jsNumber(num n) => n is int || n == n.truncateToDouble() ? n.toInt().toString() : n.toString();
