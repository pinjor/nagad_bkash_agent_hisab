// কর্মচারী rules, ported from src/features/employees/Employees.tsx.
import '../../core/l10n/text.dart';
import '../../core/l10n/formats.dart';
import '../../core/api/models.dart';
import '../../core/money.dart';

Map<String, String> get _names => {
  'CASH_IN': tr('staff.039'),
  'CASH_OUT': tr('staff.040'),
  'FLEXI': tr('staff.041'),
  'LEND': tr('staff.029'),
  'BORROW': tr('staff.031'),
  'REPAY_IN': tr('staff.042'),
  'REPAY_OUT': tr('staff.043'),
  'OPENING': tr('staff.044'),
};

/// One line of a staff member's `কাজ` timeline (web `activityLine`).
String activityLine(StaffActivity row, Digits digits) {
  final money = taka(row.amountPaisa, digits);
  final time = formatDate(currentLang, row.at, DateStyle.stamp);
  if (row.kind == 'person') return tr('staff.045', {'detail': row.detail, 'time': time});
  if (row.kind == 'loan') return tr('staff.046', {'p': row.detail == 'lend' ? tr('staff.029') : tr('staff.031'), 'money': money, 'time': time});
  return '${_names[row.detail] ?? row.detail} $money${row.phone.isNotEmpty ? ' · ${row.phone}' : ''} · $time';
}

/// `^01\d{9}$`, as the web checks staff phones.
bool staffPhoneOk(String phone) => RegExp(r'^01\d{9}$').hasMatch(phone);

/// Web `pinDigits`: ASCII digits only, at most 4.
String pinDigits(String value) {
  final d = normalizeDigits(value).replaceAll(RegExp(r'\D'), '');
  return d.length > 4 ? d.substring(0, 4) : d;
}
