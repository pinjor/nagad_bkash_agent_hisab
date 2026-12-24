import 'package:flutter/material.dart';

import '../../core/pockets.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/pocket_mark.dart';
import '../../core/widgets/send_summary.dart';

/// The entry's `.send-summary` step: the amount, the rows, and সেভ করুন.
class EntrySummary extends StatelessWidget {
  const EntrySummary({
    super.key,
    required this.total,
    required this.kind,
    required this.pocket,
    required this.item,
    required this.qty,
    required this.phone,
    required this.balance,
    required this.error,
    required this.onSave,
  });

  final String total, kind, pocket, item, qty, balance, error;

  /// Null when the pocket takes no phone (PHARMA, MOBILE).
  final String? phone;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      children: [
        SummaryTotal(total),
        SummaryRow('ধরন', kind),
        SummaryRow('পকেট', pocketById(pocket).nameBn, leading: PocketMark(pocketId: pocket, size: 22)),
        if (pocket == 'PHARMA') ...[SummaryRow('ওষুধের নাম', item), SummaryRow('পরিমাণ', qty)],
        if (pocket == 'MOBILE') SummaryRow('মোবাইলের নাম', item),
        if (phone != null) SummaryRow('ফোন', phone!),
        SummaryRow('ব্যবহারযোগ্য ব্যালেন্স', balance),
        if (error.isNotEmpty) Center(child: FormError(error)),
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('entry-save'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: HisabColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(
              fontFamily: 'NotoSansBengali',
              fontFamilyFallback: ['HindSiliguri'],
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: onSave,
          child: const Text('সেভ করুন'),
        ),
      ],
    );
  }
}
