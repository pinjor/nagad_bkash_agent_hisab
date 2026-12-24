import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../auth/session_actions.dart';
import 'pin_change_sheet.dart';
import 'profile_card.dart';
import 'settings_parts.dart';

/// সেটিংস (web Settings.tsx).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _phone = '', _pin = '', _error = '';
  int? _staff;
  bool _editingShop = false;
  final _shop = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _shop.dispose();
    super.dispose();
  }

  /// Web effects: `/api/me` while online; `/api/employees` for the owner while online.
  Future<void> _load() async {
    final s = ref.read(hisabControllerProvider);
    if (!s.online) return;
    final api = ref.read(hisabApiProvider);
    try {
      final me = await api.me();
      if (mounted) {
        setState(() {
          _phone = me.phone;
          _pin = me.pin;
        });
      }
    } catch (_) {}
    if (s.role != 'admin') return;
    try {
      final rows = await api.employees();
      if (mounted) setState(() => _staff = rows.length);
    } catch (_) {
      if (mounted) setState(() => _staff = null);
    }
  }

  void _setError(String e) {
    if (mounted) setState(() => _error = e);
  }

  Future<void> _shopTap(String current) async {
    if (!_editingShop) {
      _shop.text = current;
      setState(() => _editingShop = true);
      return;
    }
    final next = _shop.text.trim();
    if (next.isEmpty) return;
    try {
      await ref.read(hisabApiProvider).renameShop(next);
      final store = ref.read(localStoreProvider);
      await store.updateSettings(SettingsCompanion(shopName: Value(next)));
      final session = await store.session();
      if (session != null) await store.saveSession(session.copyWith(shopName: next));
      if (mounted) {
        setState(() {
          _editingShop = false;
          _error = '';
        });
      }
    } catch (_) {
      _setError('নাম সেভ হয়নি');
    }
  }

  Future<void> _resetPin() async {
    final next = await showHisabSheet<String>(context, builder: (_) => const PinChangeSheet());
    if (next != null && mounted) {
      setState(() {
        _pin = next;
        _error = '';
      });
    }
  }

  Future<void> _digits(String value) async {
    try {
      await ref.read(localStoreProvider).updateSettings(SettingsCompanion(digits: Value(value)));
    } catch (_) {
      _setError('সেভ হয়নি। আবার চেষ্টা করুন।');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(hisabControllerProvider.select((s) => s.online), (was, now) {
      if (now && was != now) unawaited(_load());
    });
    final s = ref.watch(hisabControllerProvider);
    final admin = s.role == 'admin';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            ProfileCard(
              isAdmin: admin,
              name: s.userName,
              phone: _phone,
              pin: _pin,
              onPhone: (p) => setState(() => _phone = p),
              onError: _setError,
              onReset: _resetPin,
            ),
            SettingsGroup(title: 'দোকান', children: [
              SettingItem(
                icon: 'store',
                title: 'দোকানের নাম',
                body: _editingShop
                    ? TextField(key: const Key('shop-name'), controller: _shop, maxLength: 60, autofocus: true)
                    : Text(s.shopName, style: settingsSub),
                trailing: admin
                    ? EditButton(key: const Key('shop-edit'), editing: _editingShop, onTap: () => _shopTap(s.shopName))
                    : null,
              ),
              SettingItem(icon: 'languages', title: 'সংখ্যা', below: DigitsSwitch(value: s.digits, onChanged: _digits)),
            ]),
            if (admin)
              SettingsGroup(title: 'কর্মচারী', children: [
                SettingItem(
                  icon: 'user-plus',
                  title: 'সব কর্মচারী',
                  body: _staff == null ? null : Text('${formatNumber(_staff!, s.digits)} জন', style: settingsSub),
                  trailing: SmallOutlined(label: 'দেখুন', onTap: () => context.go('/employees')),
                ),
              ]),
            SettingsGroup(children: [
              SettingItem(
                icon: 'log-out',
                title: 'লগ আউট',
                danger: true,
                trailing: SmallOutlined(label: 'লগ আউট', danger: true, onTap: () => logout(ref)),
              ),
            ]),
            if (_error.isNotEmpty) FormError(_error),
          ],
        ),
      ],
    );
  }
}
