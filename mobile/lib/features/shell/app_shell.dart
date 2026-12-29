import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/ui/tokens.dart';
import '../../core/widgets/hisab_icon.dart';
import 'notification_bell.dart';
import 'page_chrome.dart';
import '../../core/theme/hisab_palette.dart';

typedef _NavItem = ({String to, String label, String icon});

// Same five places as the web's Shell.tsx `items`; the redesign (ADR-0012) puts the
// most used one, নতুন হিসাব, in the middle as a raised button.
List<_NavItem> get _items => [
  (to: '/', label: tr('nav.home'), icon: 'house'),
  (to: '/people', label: tr('shell.012'), icon: 'users'),
  (to: '/entry', label: tr('shell.013'), icon: 'plus'),
  (to: '/reports', label: tr('shell.014'), icon: 'chart-no-axes-combined'),
  (to: '/settings', label: tr('shell.015'), icon: 'settings'),
];

/// Slim top bar (back or title, page note, sync chip, notification bell) and the bottom bar.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(hisabControllerProvider);
    final detail = ref.watch(pageTitleProvider);
    final back = ref.watch(pageBackProvider);
    final link = shellLink(online: s.online, serverOk: s.serverOk, pending: s.pending, digits: s.digits);
    final note = shellNote(location, s.role, detail, note: ref.watch(pageNoteProvider));

    return PopScope(
      canPop: back == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back?.call();
      },
      child: Scaffold(
        backgroundColor: context.hx.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(back == null ? Hx.s4 : Hx.s1, Hx.s2, Hx.s3, Hx.s2),
                child: Row(
                  children: [
                    if (back != null)
                      IconButton(tooltip: tr('core.022'), icon: const Icon(Icons.arrow_back_rounded, size: 26), onPressed: back),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(shellTitle(location, s.role, detail),
                              key: const Key('shell-title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.hx.title.copyWith(height: 1.2)),
                          Text(note, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.hx.caption),
                        ],
                      ),
                    ),
                    if (link.isNotEmpty) ...[
                      Flexible(
                        child: _SyncChip(
                          text: link,
                          offline: !s.online,
                          onTap: () => ref.read(hisabControllerProvider.notifier).syncNow(),
                        ),
                      ),
                      const SizedBox(width: Hx.s2),
                    ],
                    const NotificationBell(),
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
    final fg = offline ? context.hx.danger : context.hx.warn;
    return Material(
      key: const Key('sync-chip'),
      color: offline ? context.hx.moneyOutSoft : context.hx.warnSoft,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(offline ? Icons.cloud_off_rounded : Icons.sync_rounded, size: 16, color: fg),
            const SizedBox(width: 4),
            Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg)),
            ),
          ]),
        ),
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
      decoration: BoxDecoration(
        color: context.hx.surface,
        border: Border(top: BorderSide(color: context.hx.line)),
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
    final colour = active ? context.hx.brand : context.hx.inkMuted;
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
                color: active ? context.hx.brandSoft : Colors.transparent,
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
                color: active ? context.hx.brandStrong : context.hx.brand,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: context.hx.shadowBrand, blurRadius: 12, offset: const Offset(0, 4))],
              ),
              alignment: Alignment.center,
              child: HisabIcon(item.icon, size: 28, color: context.hx.onBrand),
            ),
            const SizedBox(height: 3),
            _NavLabel(item.label, colour: active ? context.hx.brand : context.hx.ink, active: true),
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
