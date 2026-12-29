import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/local_store.dart';
import '../../core/money.dart';
import '../../core/pockets.dart';
import '../../core/providers.dart';
import '../../core/ui/components.dart';
import '../../core/ui/pocket_picker.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/kind_toggle.dart';
import '../../core/widgets/saved_popup.dart';
import '../../core/widgets/send_card.dart';
import '../../core/widgets/send_summary.dart';
import '../../core/widgets/taka_field.dart';
import 'entry_logic.dart';
import 'tothy_logic.dart';
import 'tothy_section.dart';
import '../../core/theme/hisab_palette.dart';

/// নতুন হিসাব (web Entry.tsx): write the entry, confirm it in a sheet, save.
/// [info] opens it with the তথ্য section expanded (`/entry?info=1`).
class EntryScreen extends ConsumerStatefulWidget {
  const EntryScreen({super.key, this.info = false});
  final bool info;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> {
  final _phone = TextEditingController();
  final _item = TextEditingController();
  final _qty = TextEditingController();
  final _amount = TextEditingController();
  late final _tothy = TothyForm(open: widget.info);
  bool _confirming = false;
  String _kind = 'CASH_IN';
  String _pocket = 'CASH';
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_phone, _item, _qty, _amount]) {
      c.dispose();
    }
    _tothy.dispose();
    super.dispose();
  }

  String _problem(int balance) {
    final problem = entryProblem(
      kind: _kind,
      pocket: _pocket,
      amount: _amount.text,
      phone: _phone.text,
      item: _item.text,
      qty: _qty.text,
      balance: balance,
    );
    return problem.isNotEmpty ? problem : tothyError(_tothy.value, _pocket) ?? '';
  }

  /// পরবর্তী: check the entry, then ask in the confirm sheet (ADR-0012) and save.
  Future<void> _review(int balance, Digits digits) async {
    final problem = _problem(balance);
    setState(() => _error = problem);
    if (problem.isNotEmpty || _confirming) return;
    _confirming = true;
    final paisa = tryPaisa(_amount.text) ?? 0;
    final item = _item.text.trim();
    final qty = _qty.text.trim();
    final info = _tothy.value;
    final ok = await showConfirmSheet(
      context,
      title: kindLabel(_kind),
      amount: '৳${formatNumber(paisa / 100, digits)}',
      tone: _kind == 'CASH_IN' ? MoneyKind.moneyIn : MoneyKind.moneyOut,
      lines: [
        ConfirmLine('ধরন', kindLabel(_kind)),
        ConfirmLine('পকেট', pocketById(_pocket).nameBn, pocketId: _pocket),
        if (_pocket == 'PHARMA') ...[ConfirmLine('ওষুধের নাম', item), ConfirmLine('পরিমাণ', qty)],
        if (_pocket == 'MOBILE') ConfirmLine('মোবাইলের নাম', item),
        if (!skipsPhone(_pocket)) ConfirmLine('ফোন', phoneDigits(_phone.text)),
        if (info.open && ownPhone(_pocket)) ConfirmLine('গ্রাহকের ফোন', tothyPhone(info, _pocket, _phone.text)),
        if (info.open) ConfirmLine('নাম', info.name.trim()),
        if (info.open && info.photos.isNotEmpty)
          ConfirmLine(
            'ছবি',
            '${formatNumber(info.photos.length, digits)} টি · ${info.photos.map((p) => photoKindLabel(p.kind)).join(', ')}',
          ),
        ConfirmLine('ব্যবহারযোগ্য ব্যালেন্স', taka(balance, digits)),
      ],
      confirmKey: const Key('entry-save'),
    );
    _confirming = false;
    if (ok && mounted) await _save(balance, digits);
  }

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
      final tothy = _tothy.value;
      final infoPhone = tothyPhone(tothy, pocket, _phone.text);
      final store = ref.read(localStoreProvider);
      await store.queueEntry(
        txnType: kind,
        pocketId: pocket,
        amountPaisa: amount,
        phone: skipsPhone(pocket) ? '' : phoneDigits(_phone.text),
        party: entryParty(pocket, _item.text, _qty.text),
        info: tothy.open
            ? TxnInfoInput(phone: infoPhone, name: tothy.name, address: tothy.address, remarks: tothy.remarks)
            : null,
      );
      if (tothy.open && tothy.photos.isNotEmpty) {
        await store.queuePhotos(infoPhone, [
          for (final p in tothy.photos) (kind: p.kind, bytes: p.bytes, contentType: p.contentType),
        ]);
      }
      if (!mounted) return;
      for (final c in [_amount, _phone, _item, _qty]) {
        c.clear();
      }
      _tothy.reset(open: widget.info);
      setState(() {});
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
    return Column(children: [
      Expanded(
        // A short form: build it whole so every field can be scrolled to.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Hx.s4, Hx.s2, Hx.s4, Hx.s6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            KindToggle(
              items: [for (final (id, label) in entryKinds) (id, label, id == 'CASH_IN')],
              value: _kind,
              onChanged: (id) => setState(() => _kind = id),
            ),
            // পকেট, then টাকার পরিমাণ, then ফোন (ADR-0016).
            const SizedBox(height: Hx.s5),
            Text('পকেট', style: context.hx.heading),
            const SizedBox(height: Hx.s2),
            PocketPicker(value: _pocket, onChanged: (id) => setState(() => _pocket = id)),
            SendCard(
              children: [
                TakaField(controller: _amount, fieldKey: const Key('entry-amount')),
                Text(
                  'ব্যবহারযোগ্য ব্যালেন্স: ${taka(balance, digits)}',
                  textAlign: TextAlign.center,
                  style: context.hx.label,
                ),
              ],
            ),
            if (!skipsPhone(_pocket) || _pocket == 'PHARMA' || _pocket == 'MOBILE')
              SendCard(
                children: [
                  if (!skipsPhone(_pocket))
                    SendInput(
                      fieldKey: const Key('entry-phone'),
                      label: 'ফোন',
                      hint: 'ফোন নম্বর, ০১ দিয়ে ১১ সংখ্যা',
                      controller: _phone,
                      keyboard: TextInputType.phone,
                      formatters: const [phoneDigitsFormatter],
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
            const SizedBox(height: Hx.s2),
            TothySection(form: _tothy, pocket: _pocket, entryPhone: _phone),
          ]),
        ),
      ),
      HxActionBar(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: Hx.s2), child: FormError(_error)),
          SendNextButton(onPressed: () => _review(balance, digits)),
        ]),
      ),
    ]);
  }
}
