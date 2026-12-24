// Entry rules, ported from the web's src/features/entry/Entry.tsx (`ready`, `party`).
import '../../core/money.dart';

const entryKinds = [('CASH_IN', 'টাকা ঢুকেছে'), ('CASH_OUT', 'টাকা বের হয়েছে')];

String kindLabel(String kind) => kind == 'CASH_OUT' ? 'টাকা বের হয়েছে' : 'টাকা ঢুকেছে';

/// PHARMA and MOBILE entries carry no phone.
bool skipsPhone(String pocket) => pocket == 'PHARMA' || pocket == 'MOBILE';

/// The typed amount in paisa (`''` counts as 0), or null when it is not valid Taka.
int? parseAmount(String amount) {
  try {
    return toPaisa(amount.isEmpty ? '0' : amount);
  } on FormatException {
    return null;
  }
}

/// The first problem with the form, in the web's order; `''` when it can be saved.
/// [balance] is the total of all pockets in paisa.
String entryProblem({
  required String kind,
  required String pocket,
  required String amount,
  required String phone,
  required String item,
  required String qty,
  required int balance,
}) {
  final parsed = parseAmount(amount);
  if (parsed == null) return 'সঠিক টাকা লিখুন';
  if (parsed == 0) return 'টাকার পরিমাণ দিন';
  if (kind == 'CASH_OUT' && parsed > balance) return 'ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না';
  if (pocket == 'PHARMA' && item.trim().isEmpty) return 'ওষুধের নাম দিন';
  if (pocket == 'PHARMA' && qty.trim().isEmpty) return 'পরিমাণ দিন';
  if (pocket == 'MOBILE' && item.trim().isEmpty) return 'মোবাইলের নাম দিন';
  if (!skipsPhone(pocket) && !phoneOk(phoneDigits(phone))) return 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে';
  return '';
}

/// The `party` saved with the entry: "name × qty" for PHARMA, the model for MOBILE.
String entryParty(String pocket, String item, String qty) => switch (pocket) {
  'PHARMA' => '${item.trim()} × ${qty.trim()}',
  'MOBILE' => item.trim(),
  _ => '',
};
