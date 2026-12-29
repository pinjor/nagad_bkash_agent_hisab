import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import '../../core/money.dart';
import '../../core/l10n/text.dart';
import '../../core/l10n/formats.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/saved_popup.dart';
import '../auth/session_actions.dart';
import '../shell/page_chrome.dart';
import 'backup_tile.dart';
import 'reset_tile.dart';
import 'opening_edit_sheet.dart';
import 'pin_change_sheet.dart';
import 'profile_card.dart';
import 'settings_pages.dart';
import 'settings_parts.dart';
import '../../core/ui/pull_refresh.dart';
import '../../core/theme/hisab_palette.dart';

/// সেটিংস (web Settings.tsx).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _phone = '', _pin = '', _error = '';
  String? _lastBackup;

  /// From `/api/me` (ADR-0022): null until it loads, so the owner's badge never flashes অ্যাডমিন.
  bool? _owner;
  bool _resetAllowed = false;
  int? _staff;
  bool _editingShop = false;

  /// '' = the list; 'profile', 'help' or 'legal' = that page, with a back arrow.
  String _page = '';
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
          _lastBackup = me.lastExportAt;
          _owner = me.owner;
          _resetAllowed = me.owner && me.resetAllowed;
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
      _setError(tr('settings.017'));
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

  /// ভাষা (ADR-0026): switches at once and is sent to the account (kept pending while offline).
  Future<void> _lang(Lang value) async {
    try {
      await ref.read(hisabControllerProvider.notifier).setLang(value);
    } catch (_) {
      _setError(tr('shell.001'));
    }
  }

  /// থিম (ADR-0025): recolours at once; the choice is kept on this phone.
  Future<void> _theme(String value) async {
    try {
      await ref.read(hisabControllerProvider.notifier).setTheme(value);
    } catch (_) {
      _setError(tr('shell.001'));
    }
  }

  /// শুরুর হিসাব এডিট (ADR-0019): the server has it once saved; sync to refresh the pockets.
  Future<void> _editOpening() async {
    final saved = await showHisabSheet<bool>(context, builder: (_) => const OpeningEditSheet());
    if (saved != true || !mounted) return;
    unawaited(showSavedPopup(context, title: tr('khata.057'), detail: tr('shell.053')));
    await ref.read(hisabControllerProvider.notifier).syncNow();
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('settings.076')),
        content: Text(tr('settings.077')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('shell.043'))),
          FilledButton(
            key: const Key('logout-confirm'),
            style: FilledButton.styleFrom(backgroundColor: context.hx.danger, minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('shell.079')),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await logout(ref);
  }

  void _open(String page) => setState(() {
    _page = page;
    _error = '';
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(hisabControllerProvider.select((s) => s.online), (was, now) {
      if (now && was != now) unawaited(_load());
    });
    final s = ref.watch(hisabControllerProvider);
    final admin = s.role == 'admin';
    final version = ref.watch(appVersionProvider).value ?? '';
    final error = _error.isEmpty
        ? const SizedBox.shrink()
        : Padding(padding: const EdgeInsets.only(top: 12), child: FormError(_error));

    if (_page.isNotEmpty) {
      final titles = {'profile': tr('settings.078'), 'help': tr('settings.079'), 'legal': tr('settings.080')};
      return PullRefresh(then: _load, child: ListView(
        physics: pullPhysics,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          PageChrome(
            title: titles[_page]!,
            onBack: () => _open(''),
            child: switch (_page) {
              'profile' => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  ProfileCard(
                    isAdmin: admin,
                    name: s.userName,
                    phone: _phone,
                    pin: _pin,
                    onPhone: (p) => setState(() => _phone = p),
                    onError: _setError,
                    onReset: _resetPin,
                  ),
                  error,
                ]),
              'help' => const HelpPage(),
              _ => const LegalPage(),
            },
          ),
        ],
      ));
    }

    return PullRefresh(then: _load, child: ListView(
      physics: pullPhysics,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 22,
          children: [
            _ProfileHeader(name: storedText(currentLang, s.userName), phone: _phone, admin: admin, owner: _owner),
            SettingsGroup(title: tr('settings.081'), children: [
              SettingTile(
                key: const Key('open-profile'),
                icon: Icons.person_outline_rounded,
                title: tr('settings.078'),
                subtitle: tr('settings.082'),
                onTap: () => _open('profile'),
              ),
              SettingTile(
                icon: Icons.notifications_none_rounded,
                title: tr('shell.022'),
                trailing: TilePill(tr('settings.083'), tone: context.hx.inkMuted, fill: context.hx.surfaceSunk),
              ),
              SettingTile(
                icon: Icons.translate_rounded,
                title: tr('settings.084'),
                below: LangSwitch(value: s.lang, onChanged: _lang),
              ),
              SettingTile(
                icon: Icons.dark_mode_outlined,
                title: tr('settings.085'),
                below: ThemeSwitch(value: s.theme, onChanged: _theme),
              ),
            ]),
            SettingsGroup(title: tr('settings.086'), children: [
              SettingTile(
                icon: Icons.storefront_outlined,
                title: tr('settings.087'),
                body: _editingShop
                    ? TextField(key: const Key('shop-name'), controller: _shop, maxLength: 60, autofocus: true)
                    : Text(storedText(currentLang, s.shopName), style: settingsSub(context)),
                trailing: admin
                    ? EditButton(key: const Key('shop-edit'), editing: _editingShop, onTap: () => _shopTap(s.shopName))
                    : null,
              ),
              if (admin)
                SettingTile(
                  key: const Key('open-employees'),
                  icon: Icons.groups_outlined,
                  title: tr('settings.088'),
                  subtitle: _staff == null ? null : tr('settings.089', {'p': formatNumber(_staff!, s.digits)}),
                  onTap: () => context.go('/employees'),
                ),
              if (admin) BackupTile(last: _lastBackup, onSaved: (at) => setState(() => _lastBackup = at)),
              if (admin)
                SettingTile(
                  key: const Key('open-opening'),
                  icon: Icons.account_balance_wallet_outlined,
                  title: tr('shell.053'),
                  subtitle: tr('settings.009'),
                  onTap: _editOpening,
                ),
            ]),
            if (admin && _resetAllowed)
              SettingsGroup(title: tr('settings.090'), children: [
                ResetTile(onBackup: (at) => setState(() => _lastBackup = at)),
              ]),
            SettingsGroup(title: tr('settings.091'), children: [
              SettingTile(
                key: const Key('open-help'),
                icon: Icons.help_outline_rounded,
                title: tr('settings.079'),
                onTap: () => _open('help'),
              ),
              SettingTile(
                key: const Key('open-legal'),
                icon: Icons.shield_outlined,
                title: tr('settings.080'),
                onTap: () => _open('legal'),
              ),
              SettingTile(
                icon: Icons.info_outline_rounded,
                title: tr('settings.092'),
                trailing: version.isEmpty ? null : Text(version, style: settingsSub(context)),
              ),
            ]),
            SettingsGroup(children: [
              SettingTile(
                key: const Key('logout'),
                icon: Icons.logout_rounded,
                title: tr('shell.079'),
                danger: true,
                onTap: _confirmLogout,
              ),
            ]),
            if (_error.isNotEmpty) FormError(_error),
          ],
        ),
      ],
    ));
  }
}

/// The list's head: the initial in a circle, the name, the phone, and the role.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.phone, required this.admin, required this.owner});
  final String name, phone;
  final bool admin;
  final bool? owner;

  @override
  Widget build(BuildContext context) {
    final face = String.fromCharCodes((name.isEmpty ? tr('stored.ownerDefault') : name).runes.take(1));
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(spacing: 6, children: [
        CircleAvatar(
          radius: 42,
          backgroundColor: context.hx.brand,
          child: Text(face, style: TextStyle(color: context.hx.onBrand, fontSize: 34, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 4),
        Text(name.isEmpty ? tr('shell.078') : name, style: context.hx.title, textAlign: TextAlign.center),
        Text(phone.isEmpty ? tr('khata.007') : phone, style: context.hx.label),
        TilePill(!admin ? tr('shell.027') : owner == false ? tr('settings.093') : tr('stored.ownerDefault')),
      ]),
    );
  }
}
