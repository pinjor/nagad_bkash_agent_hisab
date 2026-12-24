import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/dates.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/features/employees/staff_logic.dart';

const _at = '2026-12-24T04:30:00.000Z';

StaffActivity _row(String kind, String detail, {int paisa = 0, String phone = ''}) =>
    StaffActivity(at: _at, kind: kind, detail: detail, amountPaisa: paisa, phone: phone);

void main() {
  test('activity lines', () {
    final time = bnStamp(_at);
    expect(activityLine(_row('person', 'করিম'), Digits.bn), 'নতুন মানুষ করিম · $time');
    expect(activityLine(_row('loan', 'lend', paisa: 50000), Digits.bn), 'ধার দিয়েছে ৳ ৫০০ · $time');
    expect(activityLine(_row('loan', 'borrow', paisa: 50000), Digits.en), 'ধার নিয়েছে ৳ 500 · $time');
    expect(activityLine(_row('txn', 'CASH_IN', paisa: 10000, phone: '01711111111'), Digits.bn),
        'টাকা ঢুকিয়েছে ৳ ১০০ · 01711111111 · $time');
    expect(activityLine(_row('txn', 'OPENING', paisa: 100000), Digits.bn), 'শুরুর হিসাব দিয়েছে ৳ ১,০০০ · $time');
    expect(activityLine(_row('txn', 'REPAY_OUT', paisa: 100), Digits.bn), 'ফেরত দিয়েছে ৳ ১ · $time');
    expect(activityLine(_row('txn', 'WEIRD', paisa: 100), Digits.bn), 'WEIRD ৳ ১ · $time');
  });
}
