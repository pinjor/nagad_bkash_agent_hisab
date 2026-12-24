import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/hisab_theme.dart';
import 'core/update/version_gate.dart';
import 'features/auth/session_actions.dart';
import 'features/auth/session_gate.dart';
import 'features/entry/entry_screen.dart';
import 'features/home/home_screen.dart';
import 'features/khata/khata_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/placeholder_page.dart';

Page<void> _page(GoRouterState state, Widget child) => NoTransitionPage(key: state.pageKey, child: child);

/// Routes of the web app. Screens are placeholders until Plan 3.
GoRouter buildRouter({String initialLocation = '/'}) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppShell(location: state.uri.path, onLogout: logout, child: child),
          routes: [
            GoRoute(path: '/', pageBuilder: (c, s) => _page(s, const HomeScreen())),
            GoRoute(path: '/entry', pageBuilder: (c, s) => _page(s, const EntryScreen())),
            GoRoute(path: '/people', pageBuilder: (c, s) => _page(s, const KhataScreen())),
            GoRoute(path: '/reports', pageBuilder: (c, s) => _page(s, const PlaceholderPage('রিপোর্ট'))),
            GoRoute(path: '/settings', pageBuilder: (c, s) => _page(s, const PlaceholderPage('সেটিংস'))),
            GoRoute(path: '/employees', pageBuilder: (c, s) => _page(s, const PlaceholderPage('কর্মচারী'))),
          ],
        ),
      ],
    );

class HisabApp extends StatefulWidget {
  const HisabApp({super.key, this.router, this.gate = true});

  /// Injected in tests; built once otherwise.
  final GoRouter? router;

  /// Wrap the app in the update gate (off in shell tests).
  final bool gate;

  @override
  State<HisabApp> createState() => _HisabAppState();
}

class _HisabAppState extends State<HisabApp> {
  late final GoRouter _router = widget.router ?? buildRouter();

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'HISAB360',
        debugShowCheckedModeBanner: false,
        theme: hisabTheme(),
        routerConfig: _router,
        builder: (context, child) {
          final app = SessionGate(onLoggedIn: () => _router.go('/'), child: child!);
          return widget.gate ? VersionGate(child: app) : app;
        },
      );
}
