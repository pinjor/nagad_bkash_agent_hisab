import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_icon.dart';
import 'page_chrome.dart';

typedef _NavItem = ({String to, String label, String icon});

// Same five places as the web's Shell.tsx `items`; the redesign (ADR-0012) puts the
// most used one, নতুন হিসাব, in the middle as a raised button.
const List<_NavItem> _items = [
  (to: '/', label: 'হোম', icon: 'house'),
  (to: '/people', label: 'খাতা', icon: 'users'),
  (to: '/entry', label: 'নতুন হিসাব', icon: 'plus'),
  (to: '/reports', label: 'রিপোর্ট', icon: 'chart-no-axes-combined'),
  (to: '/settings', label: 'সেটিংস', icon: 'settings'),
];

/// Slim top bar (back or title, page note, sync chip, avatar menu) and the bottom bar.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child, this.onLogout});
  final String location;
  final Widget child;

  /// Called from the avatar menu's লগ আউট.
  final Future<void> Function(WidgetRef ref)? onLogout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(hisabControllerProvider);
    final detail = ref.watch(pageTitleProvider);
    final back = ref.watch(pageBackProvider);
    final link = shellLink(online: s.online, serverOk: s.serverOk, pending: s.pending, digits: s.digits);
    final note = shellNote(location, s.role, detail);

    return PopScope(
      canPop: back == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back?.call();
      },
      child: Scaffold(
        backgroundColor: Hx.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(back == null ? Hx.s4 : Hx.s1, Hx.s2, Hx.s3, Hx.s2),
                child: Row(
                  children: [
                    if (back != null)
                      IconButton(tooltip: 'পেছনে', icon: const Icon(Icons.arrow_back_rounded, size: 26), onPressed: back),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(shellTitle(location, s.role, detail),
                              key: const Key('shell-title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Hx.title.copyWith(height: 1.2)),
                          Text(note, maxLines: 1, overflow: TextOverflow.ellipsis, style: Hx.caption),
                        ],
                      ),
                    ),
                    if (link.isNotEmpty) ...[
                      _SyncChip(
                        text: link,
                        offline: !s.online,
                        onTap: () => ref.read(hisabControllerProvider.notifier).syncNow(),
                      ),
                      const SizedBox(width: Hx.s2),
                    ],
                    _AvatarMenu(name: s.userName, shop: s.shopName, onLogout: () => onLogout?.call(ref)),
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
        bottomNavigationBar: _MainNav(location: location),
      ),
    );
  }
}

/// Sync state (offline, phone-only entries, slow server); a tap tries to sync now.
class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.text, required this.offline, required this.onTap});
  final String text;
  final bool offline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = offline ? Hx.danger : Hx.warn;
    return Material(
      key: const Key('sync-chip'),
      color: offline ? Hx.moneyOutSoft : Hx.warnSoft,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(offline ? Icons.cloud_off_rounded : Icons.sync_rounded, size: 16, color: fg),
            const SizedBox(width: 4),
            Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg)),
          ]),
        ),
      ),
    );
  }
}

/// Round initial; the menu names the user and shop and holds লগ আউট.
class _AvatarMenu extends StatelessWidget {
  const _AvatarMenu({required this.name, required this.shop, required this.onLogout});
  final String name, shop;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final shown = name.isEmpty ? 'নাম' : name;
    final face = name.isEmpty ? 'ম' : String.fromCharCodes(name.runes.take(1));
    return PopupMenuButton<String>(
      key: const Key('name-chip'),
      tooltip: shown,
      position: PopupMenuPosition.under,
      onSelected: (v) {
        if (v == 'logout') onLogout();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(shown, style: Hx.bodyStrong),
            if (shop.isNotEmpty) Text(shop, style: Hx.caption),
          ]),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'logout',
          child: Row(children: [
            Icon(Icons.logout_rounded, size: 20, color: Hx.danger),
            SizedBox(width: Hx.s2),
            Text('লগ আউট', style: TextStyle(color: Hx.danger, fontWeight: FontWeight.w600)),
          ]),
        ),
      ],
      child: CircleAvatar(
        radius: 19,
        backgroundColor: Hx.brandSoft,
        child: Text(face, style: const TextStyle(fontWeight: FontWeight.w700, color: Hx.brand, fontSize: 16)),
      ),
    );
  }
}

/// Four tabs around a raised নতুন হিসাব button. The open tab (path === item.to) shows a
/// soft pill behind its icon and a bold brand label; other paths, such as /employees, mark none.
class _MainNav extends StatelessWidget {
  const _MainNav({required this.location});
  final String location;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('main-nav'),
      decoration: const BoxDecoration(
        color: Hx.surface,
        border: Border(top: BorderSide(color: Hx.line)),
      ),
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
      child: SafeArea(
        top: false,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final item in _items)
            Expanded(
              child: item.to == '/entry'
                  ? _NewEntryCell(item: item, active: location == item.to)
                  : _NavCell(item: item, active: item.to == location),
            ),
        ]),
      ),
    );
  }
}

class _NavCell extends StatelessWidget {
  const _NavCell({required this.item, required this.active});
  final _NavItem item;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colour = active ? Hx.brand : Hx.inkMuted;
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        borderRadius: Hx.controlRadius,
        onTap: () => context.go(item.to),
        child: Padding(
          key: Key('nav-${item.to}'),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedContainer(
              key: Key('nav-pill-${item.to}'),
              duration: const Duration(milliseconds: 180),
              width: 54,
              height: 30,
              decoration: BoxDecoration(
                color: active ? Hx.brandSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: HisabIcon(item.icon, size: 22, color: colour),
            ),
            const SizedBox(height: 3),
            _NavLabel(item.label, colour: colour, active: active),
          ]),
        ),
      ),
    );
  }
}

class _NewEntryCell extends StatelessWidget {
  const _NewEntryCell({required this.item, required this.active});
  final _NavItem item;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        borderRadius: Hx.controlRadius,
        onTap: () => context.go(item.to),
        child: Padding(
          key: Key('nav-${item.to}'),
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              key: const Key('nav-pill-/entry'),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: active ? Hx.brandStrong : Hx.brand,
                shape: BoxShape.circle,
                boxShadow: const [BoxShadow(color: Color(0x33005638), blurRadius: 12, offset: Offset(0, 4))],
              ),
              alignment: Alignment.center,
              child: HisabIcon(item.icon, size: 28, color: Hx.onBrand),
            ),
            const SizedBox(height: 3),
            _NavLabel(item.label, colour: active ? Hx.brand : Hx.ink, active: true),
          ]),
        ),
      ),
    );
  }
}

class _NavLabel extends StatelessWidget {
  const _NavLabel(this.label, {required this.colour, required this.active});
  final String label;
  final Color colour;
  final bool active;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontSize: 12,
            height: 1.2,
            color: colour,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      );
}
