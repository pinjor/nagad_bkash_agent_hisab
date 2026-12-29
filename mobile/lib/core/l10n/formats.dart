// Dates, pocket names and stored system text in the reader's language (ADR-0026, web src/i18n/formats.ts).
// Bangla (bn and bn-en) is exactly what the screens showed before, Bangla digits whatever the digits setting.
// English is built by hand so both clients agree to the character. All times are Asia/Dhaka (UTC+6).
import '../dates.dart';
import 'messages.g.dart';
import 'stored.dart';
import 'text.dart';

enum DateStyle { stamp, longStamp, time, longDate }

const _short = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _long = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

String _clock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// A time (ISO) or a day (`YYYY-MM-DD`) as the screens show it; '' for a missing or bad value.
String formatDate(Lang lang, String value, DateStyle style) {
  final isDay = _day.hasMatch(value);
  final at = DateTime.tryParse(isDay ? '${value}T12:00:00+06:00' : value);
  if (at == null) return '';
  final iso = at.toUtc().toIso8601String();
  if (lang != Lang.en) {
    return switch (style) {
      DateStyle.stamp => bnStamp(iso),
      DateStyle.longStamp => bnLongStamp(iso),
      DateStyle.time => bnTime(iso),
      DateStyle.longDate => bnDayTitle(_ymd(at)),
    };
  }
  final d = at.toUtc().add(const Duration(hours: 6));
  return switch (style) {
    DateStyle.time => _clock(d),
    DateStyle.longDate => '${d.day} ${_short[d.month - 1]} ${d.year}',
    DateStyle.stamp => '${d.day} ${_short[d.month - 1]}, ${_clock(d)}',
    DateStyle.longStamp => '${d.day} ${_long[d.month - 1]}, ${_clock(d)}',
  };
}

String _ymd(DateTime at) {
  final d = at.toUtc().add(const Duration(hours: 6));
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// A রিপোর্ট day heading. Bangla: the date (as before). English: Today, Yesterday, else `Thu, 24 Dec` (+ year).
String dayTitle(Lang lang, String ymd, String today) {
  if (lang != Lang.en) return formatDate(lang, ymd, DateStyle.longDate);
  if (ymd == today) return 'Today';
  if (ymd == daysBefore(today, 1)) return 'Yesterday';
  final d = DateTime.parse('${ymd}T00:00:00Z');
  final year = ymd.substring(0, 4) == today.substring(0, 4) ? '' : ' ${d.year}';
  return '${_days[d.weekday - 1]}, ${d.day} ${_short[d.month - 1]}$year';
}

/// A pocket's name: the list's English for a known id, otherwise the stored (Bangla) name.
String pocketName(Lang lang, String id, String storedName) =>
    lang == Lang.en && messages.containsKey('pocket.$id') ? text(Lang.en, 'pocket.$id') : storedName;

final _storedKeys = {for (final e in stored.entries) e.value: 'stored.${e.key}'};

/// System text read from the database, in the reader's language when it is one the system writes; else as typed.
String storedText(Lang lang, String value) {
  final key = _storedKeys[value];
  return key != null && lang == Lang.en ? text(Lang.en, key) : value;
}
