import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_theme.dart';
import '../../core/widgets/hisab_icon.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/kind_toggle.dart';
import '../../core/widgets/pocket_circle.dart';
import '../../core/widgets/pocket_mark.dart';
import '../../core/widgets/saved_popup.dart';
import '../../core/widgets/send_card.dart';
import '../../core/widgets/taka_field.dart';
import '../shell/page_chrome.dart';
import 'entry_logic.dart';
import 'entry_summary.dart';

/// নতুন হিসাব (web Entry.tsx): write the entry, check the summary, save.
class EntryScreen extends ConsumerStatefulWidget {
  const EntryScreen({super.key});

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> {
  final _phone = TextEditingController();
  final _item = TextEditingController();
  final _qty = TextEditingController();
  final _amount = TextEditingController();
  bool _summary = false;
  String _kind = 'CASH_IN';
  String _pocket = 'CASH';
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_phone, _item, _qty, _amount]) {
      c.dispose();
    }
    super.dispose();
  }

  String _problem(int balance) => entryProblem(
    kind: _kind,
    pocket: _pocket,
    amount: _amount.text,
    phone: _phone.text,
    item: _item.text,
    qty: _qty.text,
    balance: balance,
  );

  void _review(int balance) {
    final problem = _problem(balance);
    setState(() {
      _error = problem;
      if (problem.isEmpty) _summary = true;
    });
  }

  void _back() => setState(() {
    _error = '';
    _summary = false;
  });

  Future<void> _save(int balance, Digits digits) async {
    if (_busy) return; // one tap, one row (Plan 3 safety fix)
    _busy = true;
    setState(() => _error = '');
    try {
      final problem = _problem(balance);
      if (problem.isNotEmpty) {
        setState(() => _error = problem);
        return;
      }
      final amount = toPaisa(_amount.text.isEmpty ? '0' : _amount.text);
      final kind = _kind;
      final pocket = _pocket;
      await ref
          .read(localStoreProvider)
          .queueEntry(
            txnType: kind,
            pocketId: pocket,
            amountPaisa: amount,
            phone: skipsPhone(pocket) ? '' : phoneDigits(_phone.text),
            party: entryParty(pocket, _item.text, _qty.text),
          );
      if (!mounted) return;
      for (final c in [_amount, _phone, _item, _qty]) {
        c.clear();
      }
      setState(() => _summary = false);
      unawaited(
        showSavedPopup(
          context,
          title: 'হিসাব সেভ হয়েছে',
          detail: '${kindLabel(kind)} · ${pocketById(pocket).nameBn} · ${taka(amount, digits)}',
        ),
      );
      await ref.read(hisabControllerProvider.notifier).syncNow();
    } catch (_) {
      if (mounted) setState(() => _error = 'সেভ হয়নি। আবার চেষ্টা করুন।');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(hisabControllerProvider);
    final balance = s.view.total;
    final digits = s.digits;
    if (_summary) {
      final paisa = parseAmount(_amount.text) ?? 0;
      return PageChrome(
        onBack: _back,
        child: EntrySummary(
          total: '৳${formatNumber(paisa / 100, digits)}',
          kind: kindLabel(_kind),
          pocket: _pocket,
          item: _item.text.trim(),
          qty: _qty.text.trim(),
          phone: skipsPhone(_pocket) ? null : phoneDigits(_phone.text),
          balance: taka(balance, digits),
          error: _error,
          onSave: () => _save(balance, digits),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        KindToggle(
          items: [for (final (id, label) in entryKinds) (id, label, id == 'CASH_IN')],
          value: _kind,
          onChanged: (id) => setState(() => _kind = id),
        ),
        SendCard(
          children: [
            CircleGrid(
              children: [
                for (final p in seedPockets)
                  PocketCircle(
                    mark: PocketMark(pocketId: p.id, size: 30),
                    name: p.nameBn,
                    tone: tintedPockets.contains(p.id) ? pocketColor(p.color) : null,
                    selected: _pocket == p.id,
                    ring: true,
                    onTap: () => setState(() => _pocket = p.id),
                  ),
              ],
            ),
            if (!skipsPhone(_pocket))
              SendInput(
                fieldKey: const Key('entry-phone'),
                label: 'ফোন',
                hint: 'ফোন নম্বর, ০১ দিয়ে ১১ সংখ্যা',
                controller: _phone,
                keyboard: TextInputType.phone,
                formatters: const [TextInputFormatter.withFunction(_onlyPhoneDigits)],
              ),
            if (_pocket == 'PHARMA') ...[
              SendInput(
                fieldKey: const Key('entry-item'),
                label: 'ওষুধের নাম',
                hint: 'যেমন নাপা',
                controller: _item,
                max: 80,
              ),
              SendInput(
                fieldKey: const Key('entry-qty'),
                label: 'পরিমাণ',
                hint: 'কতটা',
                controller: _qty,
                max: 8,
                keyboard: TextInputType.number,
              ),
            ],
            if (_pocket == 'MOBILE')
              SendInput(
                fieldKey: const Key('entry-item'),
                label: 'মোবাইলের নাম',
                hint: 'যেমন Symphony Z60',
                controller: _item,
                max: 80,
              ),
          ],
        ),
        SendCard(
          children: [
            TakaField(controller: _amount, fieldKey: const Key('entry-amount')),
            Text(
              'ব্যবহারযোগ্য ব্যালেন্স: ${taka(balance, digits)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        if (_error.isNotEmpty) Center(child: FormError(_error)),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(
              fontFamily: 'NotoSansBengali',
              fontFamilyFallback: ['HindSiliguri'],
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: () => _review(balance),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [Text('পরবর্তী'), SizedBox(width: 8), HisabIcon('arrow-right', size: 22)],
          ),
        ),
      ],
    );
  }
}

TextEditingValue _onlyPhoneDigits(TextEditingValue old, TextEditingValue next) {
  final text = phoneDigits(next.text);
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}
