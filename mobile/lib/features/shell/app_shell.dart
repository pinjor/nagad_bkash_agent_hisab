import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/hisab_icon.dart';
import 'page_chrome.dart';

typedef _NavItem = ({String to, String label, String icon});

// Web Shell.tsx `items`.
const List<_NavItem> _items = [
  (to: '/', label: 'হোম', icon: 'house'),
  (to: '/entry', label: 'নতুন হিসাব', icon: 'plus'),
  (to: '/people', label: 'খাতা', icon: 'users'),
  (to: '/reports', label: 'রিপোর্ট', icon: 'chart-no-axes-combined'),
  (to: '/settings', label: 'সেটিংস', icon: 'settings'),
];

/// Top bar (title · note · status, name chip) and bottom navigation, as the web's Shell.tsx.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child, this.onLogout});
  final String location;
  final Widget child;

  /// Called from the name chip's লগ আউট.
  final Future<void> Function(WidgetRef ref)? onLogout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(hisabControllerProvider);
    final detail = ref.watch(pageTitleProvider);
    final back = ref.watch(pageBackProvider);
    final link = shellLink(online: s.online, serverOk: s.serverOk, pending: s.pending, digits: s.digits);
    final note = shellNote(location, s.role, detail);
    final name = s.userName.isEmpty ? 'নাম' : s.userName;
    final face = s.userName.isEmpty ? 'ম' : String.fromCharCodes(s.userName.runes.take(1));

    return PopScope(
      canPop: back == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back?.call();
      },
      child: Scaffold(
        backgroundColor: HisabColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: HisabColors.card,
                  border: Border(bottom: BorderSide(color: HisabColors.border)),
                ),
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    if (back != null)
                      IconButton(tooltip: 'পেছনে', icon: const Icon(Icons.chevron_left, size: 30), onPressed: back),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shellTitle(location, s.role, detail),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.25)),
                          Text(
                            link.isEmpty ? note : '$note · $link',
                            style: TextStyle(
                              fontSize: 14,
                              color: link.isEmpty
                                  ? HisabColors.mutedForeground
                                  : (s.online ? HisabColors.owed : HisabColors.destructive),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      key: const Key('name-chip'),
                      tooltip: name,
                      position: PopupMenuPosition.under,
                      onSelected: (_) => onLogout?.call(ref),
                      itemBuilder: (_) => const [PopupMenuItem(value: 'logout', child: Text('লগ আউট'))],
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
                        decoration: BoxDecoration(color: HisabColors.accent, borderRadius: BorderRadius.circular(40)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: HisabColors.faceTint,
                            child: Text(face,
                                style: const TextStyle(fontWeight: FontWeight.w700, color: HisabColors.primary)),
                          ),
                          const SizedBox(width: 8),
                          Text(name, style: const TextStyle(fontWeight: FontWeight.w600, color: HisabColors.primary)),
                        ]),
                      ),
                    ),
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

/// The web's `.mobile-nav`: five equal cells; the open one (path === item.to) gets the
/// accent fill and bold primary text. Other paths, such as /employees, mark none.
class _MainNav extends StatelessWidget {
  const _MainNav({required this.location});
  final String location;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('main-nav'),
      decoration: const BoxDecoration(
        color: HisabColors.card,
        border: Border(top: BorderSide(color: HisabColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
      child: SafeArea(
        top: false,
        child: Row(children: [
          for (final item in _items) Expanded(child: _NavCell(item: item, active: item.to == location)),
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
    final colour = active ? HisabColors.primary : HisabColors.foreground;
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: () => context.go(item.to),
        child: Container(
          key: Key('nav-${item.to}'),
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: active
              ? BoxDecoration(color: HisabColors.accent, borderRadius: BorderRadius.circular(5))
              : null,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            HisabIcon(item.icon, size: 22, color: colour),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  color: colour,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
