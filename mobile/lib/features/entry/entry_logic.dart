// Entry rules, ported from the web's src/features/entry/Entry.tsx (`ready`, `party`).
import '../../core/l10n/text.dart';
import '../../core/money.dart';

List<(String, String)> get entryKinds => [('CASH_IN', tr('entry.001')), ('CASH_OUT', tr('entry.002'))];

String kindLabel(String kind) => kind == 'CASH_OUT' ? tr('entry.002') : tr('entry.001');

/// PHARMA and MOBILE entries carry no phone.
bool skipsPhone(String pocket) => pocket == 'PHARMA' || pocket == 'MOBILE';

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
  final parsed = tryPaisa(amount);
  if (parsed == null) return tr('core.008');
  if (parsed == 0) return tr('entry.003');
  if (kind == 'CASH_OUT' && parsed > balance) return tr('entry.004');
  if (pocket == 'PHARMA' && item.trim().isEmpty) return tr('entry.005');
  if (pocket == 'PHARMA' && qty.trim().isEmpty) return tr('entry.006');
  if (pocket == 'MOBILE' && item.trim().isEmpty) return tr('entry.007');
  if (!skipsPhone(pocket) && !phoneOk(phoneDigits(phone))) return tr('core.015');
  return '';
}

/// The `party` saved with the entry: "name × qty" for PHARMA, the model for MOBILE.
String entryParty(String pocket, String item, String qty) => switch (pocket) {
  'PHARMA' => '${item.trim()} × ${qty.trim()}',
  'MOBILE' => item.trim(),
  _ => '',
};
