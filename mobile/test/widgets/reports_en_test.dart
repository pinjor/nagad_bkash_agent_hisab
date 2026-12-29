import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/core/api/models.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/features/reports/line_detail_sheet.dart';
import 'package:hisab360/features/reports/report_logic.dart';
import 'package:hisab360/features/shell/app_shell.dart';

import '../support/screen_harness.dart';

// রিপোর্ট and তথ্য in English (ADR-0026).
const _at = '2026-12-27T10:30:00.000Z';
ReportLine _line({String type = 'CASH_IN', String pocket = 'CASH', String phone = '', String party = ''}) =>
    ReportLine(id: 'x', txnType: type, amountPaisa: 100, createdAt: _at, actor: '', pocketId: pocket, phone: phone, party: party);

void main() {
  tearDown(() => currentLang = Lang.bn);

  testWidgets('the report screen is in English offline', (t) async {
    await pumpApp(t, lang: 'en', location: '/reports', online: false);
    await settle(t);
    expect(find.text("Offline. Showing what's on this phone."), findsOneWidget);
    expect(find.text('Filter'), findsWidgets);
  });

  test('kinds, ranges, pockets and line titles are in English', () {
    currentLang = Lang.en;
    expect(kindLabel['CASH_IN'], 'Cash in');
    expect(kindLabel['REPAY_OUT'], 'Repayment made');
    expect(kindText(''), 'All types');
    expect(kindText('REPAY'), 'Repayment');
    expect(pocketText(''), 'All pockets');
    expect(pocketText('BKASH'), 'bKash');
    expect(rangeLabel(const ReportFilter(range: '7')), '7 days');
    expect(lineTitle(_line(type: 'LEND')), 'No name');
    expect(lineTitle(_line()), 'No phone');
  });

  test('the change history is in English, with the long stamp the web uses', () {
    currentLang = Lang.en;
    expect(historyText(const EditRecord(action: 'void', before: {}, after: {}, actor: '', at: _at), Digits.en),
        'Voided · Changed by unknown · 27 December, 4:30 PM');
    expect(
        historyText(
            const EditRecord(
                action: 'edit',
                before: {'amount_paisa': 40000, 'pocket_id': 'CASH'},
                after: {'amount_paisa': 50000, 'pocket_id': 'BKASH'},
                actor: 'Rahim',
                at: _at),
            Digits.en),
        'Edited: amount ৳ 400 → ৳ 500, pocket Cash → bKash · Rahim · 27 December, 4:30 PM');
    currentLang = Lang.bn;
    expect(historyText(const EditRecord(action: 'void', before: {}, after: {}, actor: 'রহিম', at: _at), Digits.bn),
        'বাতিল · রহিম · ২৭ ডিসেম্বর এ ৪:৩০ PM');
  });

  testWidgets('English, then Bangla, shows today\'s Bangla', (t) async {
    await pumpApp(t, lang: 'en', location: '/reports', online: false);
    await settle(t);
    expect(find.text("Offline. Showing what's on this phone."), findsOneWidget);
    final container = ProviderScope.containerOf(t.element(find.byType(AppShell)));
    unawaited(container.read(hisabControllerProvider.notifier).setLang(Lang.bn));
    await settle(t);
    expect(find.text('অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।'), findsOneWidget);
  });
}
