import 'api/api_error.dart';

/// Owner edit and বাতিল (ADR-0017), as the web's `owner-edit.ts`: online only, and never
/// while this phone still has rows waiting to sync.
const ownerOffline = 'বদলাতে ইন্টারনেট লাগবে';
const ownerWaiting = 'আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন';
const ownerFailed = 'বদলানো যায়নি';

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

const _copy = {
  'over_balance': 'মোট ব্যালেন্স শূন্যের নিচে যাবে',
  'already_void': 'আগেই বাতিল হয়েছে',
  'unlinked': 'এই ধারের টাকার হিসাব মেলেনি, বদলানো যাবে না',
  'bad_amount': 'সঠিক টাকা লিখুন',
  'bad_phone': 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে',
  'bad_party': 'নাম দিন',
  'bad_name': 'নাম দিন',
  'bad_address': 'ঠিকানা ২০০ অক্ষরের মধ্যে লিখুন',
  'bad_remarks': 'মন্তব্য ৩০০ অক্ষরের মধ্যে লিখুন',
  'bad_opening': 'শুরুর হিসাব এখনো দেওয়া হয়নি',
};

/// The Bangla line for a failed owner change; [repaid] fills the below_repaid message.
String ownerError(Object error, {String repaid = ''}) {
  if (error is! ApiError) return ownerFailed;
  if (error.isNetwork) return ownerOffline;
  if (error.code == 'below_repaid') return 'ফেরত হয়েছে $repaid, এর কম করা যাবে না';
  return _copy[error.code] ?? ownerFailed;
}
