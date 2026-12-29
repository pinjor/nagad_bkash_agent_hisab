import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/hisab_controller.dart';
import 'core/l10n/text.dart';
import 'core/theme/hisab_theme.dart';
import 'core/update/version_gate.dart';
import 'features/auth/session_gate.dart';
import 'features/employees/employees_screen.dart';
import 'features/entry/entry_screen.dart';
import 'features/home/home_screen.dart';
import 'features/khata/khata_screen.dart';
import 'features/reports/report_logic.dart';
import 'features/reports/reports_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/app_shell.dart';

/// `/reports?pocket=&kind=&range=`, read as the web route's validateSearch does. The key
/// makes a new query start a fresh screen (web: the effect that resets on `initial`).
Widget _reports(Uri uri) {
  final q = uri.queryParameters;
  final range = const {'today', '7', '30', 'all'}.contains(q['range']) ? q['range']! : reportDefaultRange;
  return ReportsScreen(
    key: ValueKey(uri.toString()),
    initial: ReportFilter(range: range, kind: q['kind'] ?? '', pocket: q['pocket'] ?? ''),
  );
}

Page<void> _page(GoRouterState state, Widget child) => NoTransitionPage(key: state.pageKey, child: child);

/// Routes of the web app. Screens are placeholders until Plan 3.
GoRouter buildRouter({String initialLocation = '/'}) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/', pageBuilder: (c, s) => _page(s, const HomeScreen())),
            GoRoute(
              path: '/entry',
              pageBuilder: (c, s) {
                final info = s.uri.queryParameters['info'] == '1';
                // A new key, so /entry → /entry?info=1 opens a fresh form with the section open.
                return _page(s, EntryScreen(key: ValueKey('entry-$info'), info: info));
              },
            ),
            GoRoute(path: '/people', pageBuilder: (c, s) => _page(s, const KhataScreen())),
            GoRoute(path: '/reports', pageBuilder: (c, s) => _page(s, _reports(s.uri))),
            GoRoute(path: '/settings', pageBuilder: (c, s) => _page(s, const SettingsScreen())),
            GoRoute(path: '/employees', pageBuilder: (c, s) => _page(s, const EmployeesScreen())),
          ],
        ),
      ],
    );

class HisabApp extends ConsumerStatefulWidget {
  const HisabApp({super.key, this.router, this.gate = true});

  /// Injected in tests; built once otherwise.
  final GoRouter? router;

  /// Wrap the app in the update gate (off in shell tests).
  final bool gate;

  @override
  ConsumerState<HisabApp> createState() => _HisabAppState();
}

class _HisabAppState extends ConsumerState<HisabApp> {
  late final GoRouter _router = widget.router ?? buildRouter();

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'HISAB360',
        debugShowCheckedModeBanner: false,
        theme: hisabTheme(),
        darkTheme: hisabTheme(Brightness.dark),
        // থিম (ADR-0025): only this field rebuilds the app, not every ledger change.
        themeMode: themeModeOf(ref.watch(hisabControllerProvider.select((s) => s.theme))),
        themeAnimationDuration: Duration.zero,
        routerConfig: _router,
        builder: (context, child) {
          final app = SessionGate(onLoggedIn: () => _router.go('/'), child: child!);
          // Status-bar icons stay readable on either canvas (ADR-0025).
          final dark = Theme.of(context).brightness == Brightness.dark;
          return HisabText(
            // ভাষা (ADR-0026): only this field rebuilds the texts, not every ledger change.
            lang: ref.watch(hisabControllerProvider.select((s) => s.lang)),
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
              child: widget.gate ? VersionGate(child: app) : app,
            ),
          );
        },
      );
}
