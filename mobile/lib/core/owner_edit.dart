import 'l10n/text.dart';
import 'api/api_error.dart';

/// Owner edit and বাতিল (ADR-0017), as the web's `owner-edit.ts`: online only, and never
/// while this phone still has rows waiting to sync.
String get ownerOffline => tr('core.009');
String get ownerWaiting => tr('core.010');
String get ownerFailed => tr('core.011');

/// '' when the owner may change things now; otherwise the reason to show.
Future<String> ownerReady({
  required bool online,
  required Future<void> Function() syncNow,
  required Future<int> Function() countPending,
}) async {
  if (!online) return ownerOffline;
  await syncNow();
  return await countPending() > 0 ? ownerWaiting : '';
}

Map<String, String> get _copy => {
  'over_balance': tr('core.012'),
  'already_void': tr('core.013'),
  'unlinked': tr('core.014'),
  'bad_amount': tr('core.008'),
  'bad_phone': tr('core.015'),
  'bad_party': tr('core.016'),
  'bad_name': tr('core.016'),
  'bad_address': tr('core.017'),
  'bad_remarks': tr('core.018'),
  'bad_opening': tr('core.019'),
};

/// The Bangla line for a failed owner change; [repaid] fills the below_repaid message.
String ownerError(Object error, {String repaid = ''}) {
  if (error is! ApiError) return ownerFailed;
  if (error.isNetwork) return ownerOffline;
  if (error.code == 'below_repaid') return tr('core.020', {'repaid': repaid});
  return _copy[error.code] ?? ownerFailed;
}
