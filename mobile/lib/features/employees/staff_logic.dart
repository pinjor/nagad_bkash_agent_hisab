// কর্মচারী rules, ported from src/features/employees/Employees.tsx.
import '../../core/api/models.dart';
import '../../core/dates.dart';
import '../../core/money.dart';

const _names = {
  'CASH_IN': 'টাকা ঢুকিয়েছে',
  'CASH_OUT': 'টাকা বের করেছে',
  'FLEXI': 'ফ্লেক্সি করেছে',
  'LEND': 'ধার দিয়েছে',
  'BORROW': 'ধার নিয়েছে',
  'REPAY_IN': 'ফেরত পেয়েছে',
  'REPAY_OUT': 'ফেরত দিয়েছে',
  'OPENING': 'শুরুর হিসাব দিয়েছে',
};

/// One line of a staff member's `কাজ` timeline (web `activityLine`).
String activityLine(StaffActivity row, Digits digits) {
  final money = taka(row.amountPaisa, digits);
  final time = bnStamp(row.at);
  if (row.kind == 'person') return 'নতুন মানুষ ${row.detail} · $time';
  if (row.kind == 'loan') return '${row.detail == 'lend' ? 'ধার দিয়েছে' : 'ধার নিয়েছে'} $money · $time';
  return '${_names[row.detail] ?? row.detail} $money${row.phone.isNotEmpty ? ' · ${row.phone}' : ''} · $time';
}

/// `^01\d{9}$`, as the web checks staff phones.
bool staffPhoneOk(String phone) => RegExp(r'^01\d{9}$').hasMatch(phone);

/// Web `pinDigits`: ASCII digits only, at most 4.
String pinDigits(String value) {
  final d = normalizeDigits(value).replaceAll(RegExp(r'\D'), '');
  return d.length > 4 ? d.substring(0, 4) : d;
}
