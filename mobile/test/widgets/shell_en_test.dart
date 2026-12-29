import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab360/app.dart';
import 'package:hisab360/core/api/api_error.dart';
import 'package:hisab360/core/backup.dart';
import 'package:hisab360/core/hisab_controller.dart';
import 'package:hisab360/core/l10n/text.dart';
import 'package:hisab360/core/ledger/ledger_view.dart';
import 'package:hisab360/core/money.dart';
import 'package:hisab360/core/owner_edit.dart';
import 'package:hisab360/core/ui/components.dart';

// The shell, login, shared parts and their errors in English (ADR-0026).
class _Fixed extends HisabController {
  _Fixed(this.initial);
  final HisabState initial;
  @override
  HisabState build() => initial;
  @override
  Future<void> syncNow() async {}
  void set(HisabState next) => state = next;
}

HisabState _state({Lang lang = Lang.en, bool online = true, int pending = 0}) => HisabState.initial.copyWith(
      ready: true,
      authed: true,
      online: online,
      pending: pending,
      role: 'admin',
      userName: 'মালিক',
      shopName: 'দোকান',
      digits: Digits.bn,
      view: LedgerView.empty,
      lang: lang,
    );

Future<void> _pumpShell(WidgetTester t, HisabState s) async {
  await t.pumpWidget(ProviderScope(
    overrides: [hisabControllerProvider.overrideWith(() => _Fixed(s))],
    child: HisabApp(router: buildRouter(initialLocation: '/'), gate: false),
  ));
  await t.pumpAndSettle();
}

void main() {
  tearDown(() => currentLang = Lang.bn);

  testWidgets('the tabs and the page title are in English', (t) async {
    await _pumpShell(t, _state());
    for (final label in ['Home', 'New entry', 'Ledger', 'Reports', 'Settings']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('Today'), findsWidgets);
  });

  testWidgets('the bell sheet speaks English offline', (t) async {
    await _pumpShell(t, _state(online: false, pending: 2));
    await t.tap(find.byKey(const Key('bell')));
    await t.pumpAndSettle();
    final sheet = find.byKey(const Key('bell-sheet'));
    expect(find.descendant(of: sheet, matching: find.text('You are offline')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Still on this phone: 2')), findsOneWidget);
  });

  testWidgets('a confirm sheet says Save in English by default', (t) async {
    await _pumpShell(t, _state());
    final context = t.element(find.text('Home').first);
    unawaited(showConfirmSheet(context, title: 'Cash in', amount: '৳ 10', lines: const []));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('confirm-sheet')), matching: find.text('Save')), findsOneWidget);
  });

  test('shared errors are in English', () {
    currentLang = Lang.en;
    expect(ownerError(const ApiError(409, 'over_balance')), 'Total balance would go below zero');
    expect(ownerError(const ApiError(409, 'already_void')), 'Already voided');
    expect(ownerError(const ApiError(409, 'below_repaid'), repaid: '৳ 500'), "৳ 500 has been repaid, so it can't be less than that");
    expect(ownerError(const ApiError(0, 'network')), 'Changes need the internet');
    expect(ownerError(StateError('x')), "Couldn't change it");
    expect(backupNote(null), 'No backup taken yet');
    expect(backupNote('2026-12-24T09:40:00Z'), 'Last backup: 24 Dec, 3:40 PM');
    expect(() => toPaisa('abc'), throwsA(isA<FormatException>().having((e) => e.message, 'message', 'Enter a valid amount')));
  });

  testWidgets('English, then Bangla, shows today\'s Bangla', (t) async {
    await _pumpShell(t, _state());
    expect(find.text('Ledger'), findsWidgets);
    final controller = ProviderScope.containerOf(t.element(find.text('Ledger').first)).read(hisabControllerProvider.notifier) as _Fixed;
    controller.set(_state(lang: Lang.bn));
    await t.pumpAndSettle();
    expect(find.text('খাতা'), findsWidgets);
    expect(find.text('Ledger'), findsNothing);
    expect(ownerError(const ApiError(409, 'already_void')), 'আগেই বাতিল হয়েছে');
  });
}
