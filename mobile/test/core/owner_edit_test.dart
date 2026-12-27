import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/api_error.dart';
import 'package:hisab360/core/owner_edit.dart';

void main() {
  group('ownerReady (ADR-0017, as the web)', () {
    test('offline refuses without syncing', () async {
      var synced = 0;
      final why = await ownerReady(online: false, syncNow: () async => synced++, countPending: () async => 0);
      expect(why, 'বদলাতে ইন্টারনেট লাগবে');
      expect(synced, 0);
    });

    test('syncs first, then refuses while rows are still waiting', () async {
      var synced = 0;
      final why = await ownerReady(online: true, syncNow: () async => synced++, countPending: () async => 2);
      expect(why, 'আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন');
      expect(synced, 1);
    });

    test('ready once the outbox is empty', () async {
      expect(await ownerReady(online: true, syncNow: () async {}, countPending: () async => 0), '');
    });
  });

  test('ownerError maps server codes to the web copy', () {
    expect(ownerError(const ApiError(409, 'over_balance')), 'মোট ব্যালেন্স শূন্যের নিচে যাবে');
    expect(ownerError(const ApiError(409, 'already_void')), 'আগেই বাতিল হয়েছে');
    expect(ownerError(const ApiError(409, 'unlinked')), 'এই ধারের টাকার হিসাব মেলেনি, বদলানো যাবে না');
    expect(ownerError(const ApiError(409, 'below_repaid'), repaid: '৳ ২,০০০'), 'ফেরত হয়েছে ৳ ২,০০০, এর কম করা যাবে না');
    expect(ownerError(const ApiError(400, 'bad_amount')), 'সঠিক টাকা লিখুন');
    expect(ownerError(const ApiError(400, 'bad_phone')), 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে');
    expect(ownerError(const ApiError(0, 'network')), 'বদলাতে ইন্টারনেট লাগবে');
    expect(ownerError(const ApiError(409, 'not_editable')), 'বদলানো যায়নি');
    expect(ownerError(StateError('x')), 'বদলানো যায়নি');
  });
}
