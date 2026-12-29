import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/hisab_controller.dart';
import 'login_screen.dart';
import '../../core/theme/hisab_palette.dart';

/// Login when there is no session; the app otherwise (web Provider.tsx shows `Login`).
class SessionGate extends ConsumerWidget {
  const SessionGate({super.key, required this.child, this.onLoggedIn});
  final Widget child;
  final VoidCallback? onLoggedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(hisabControllerProvider);
    if (!s.ready) {
      return Material(
        color: context.hx.background,
        child: Center(child: CircularProgressIndicator(color: context.hx.primary)),
      );
    }
    if (!s.authed) return LoginScreen(onLoggedIn: onLoggedIn);
    return child;
  }
}
