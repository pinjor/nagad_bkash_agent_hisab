import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/hisab_controller.dart';
import '../../core/theme/hisab_colors.dart';
import 'page_chrome.dart';

typedef _NavItem = ({String to, String label, IconData icon, IconData active});

// Web Shell.tsx `items`.
const List<_NavItem> _items = [
  (to: '/', label: 'হোম', icon: Icons.home_outlined, active: Icons.home),
  (to: '/entry', label: 'নতুন হিসাব', icon: Icons.add, active: Icons.add),
  (to: '/people', label: 'খাতা', icon: Icons.people_outline, active: Icons.people),
  (to: '/reports', label: 'রিপোর্ট', icon: Icons.insights_outlined, active: Icons.insights),
  (to: '/settings', label: 'সেটিংস', icon: Icons.settings_outlined, active: Icons.settings),
];

/// Top bar (title · note · status, name chip) and bottom navigation, as the web's Shell.tsx.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child, this.onLogout});
  final String location;
  final Widget child;

  /// Called from the name chip's লগ আউট.
  final Future<void> Function(WidgetRef ref)? onLogout;

  int get _index {
    final i = _items.indexWhere((item) => item.to == location);
    if (i >= 0) return i;
    return location == '/employees' ? 4 : 0;
  }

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
                        decoration: BoxDecoration(color: HisabColors.secondary, borderRadius: BorderRadius.circular(40)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: HisabColors.accent,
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
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          backgroundColor: HisabColors.card,
          indicatorColor: HisabColors.accent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) => context.go(_items[i].to),
          destinations: [
            for (final item in _items)
              NavigationDestination(icon: Icon(item.icon), selectedIcon: Icon(item.active), label: item.label),
          ],
        ),
      ),
    );
  }
}
