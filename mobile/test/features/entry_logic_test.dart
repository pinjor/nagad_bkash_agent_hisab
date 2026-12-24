import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/features/entry/entry_logic.dart';

String check({
  String kind = 'CASH_IN',
  String pocket = 'CASH',
  String amount = '100',
  String phone = '01711111111',
  String item = '',
  String qty = '',
  int balance = 50000,
}) =>
    entryProblem(kind: kind, pocket: pocket, amount: amount, phone: phone, item: item, qty: qty, balance: balance);

void main() {
  test('problems come in web order', () {
    expect(check(amount: 'abc'), 'সঠিক টাকা লিখুন');
    expect(check(amount: '1.234'), 'সঠিক টাকা লিখুন');
    expect(check(amount: ''), 'টাকার পরিমাণ দিন');
    expect(check(amount: '0'), 'টাকার পরিমাণ দিন');
    expect(check(kind: 'CASH_OUT', amount: '600'), 'ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না');
    expect(check(kind: 'CASH_IN', amount: '600'), '');
    expect(check(kind: 'CASH_OUT', amount: '500'), '');
    expect(check(pocket: 'PHARMA', phone: ''), 'ওষুধের নাম দিন');
    expect(check(pocket: 'PHARMA', phone: '', item: '  '), 'ওষুধের নাম দিন');
    expect(check(pocket: 'PHARMA', phone: '', item: 'নাপা'), 'পরিমাণ দিন');
    expect(check(pocket: 'PHARMA', phone: '', item: 'নাপা', qty: '২'), '');
    expect(check(pocket: 'MOBILE', phone: ''), 'মোবাইলের নাম দিন');
    expect(check(pocket: 'MOBILE', phone: '', item: 'Symphony Z60'), '');
    expect(check(phone: '0171'), 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে');
    expect(check(phone: '০১৭১১১১১১১১'), '');
  });

  test('earlier problems win', () {
    expect(check(kind: 'CASH_OUT', amount: '600', phone: '1'), 'ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না');
    expect(check(kind: 'CASH_OUT', amount: '600', pocket: 'PHARMA'), 'ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না');
    expect(check(amount: '', phone: '1'), 'টাকার পরিমাণ দিন');
  });

  test('party for pharmacy, mobile and others', () {
    expect(entryParty('PHARMA', ' নাপা ', ' ২ '), 'নাপা × ২');
    expect(entryParty('MOBILE', ' Symphony Z60 ', 'x'), 'Symphony Z60');
    expect(entryParty('CASH', 'a', 'b'), '');
  });
}
