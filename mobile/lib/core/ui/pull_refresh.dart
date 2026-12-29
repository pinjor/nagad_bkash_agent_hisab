import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hisab_controller.dart';
import '../theme/hisab_palette.dart';

/// Pull down to refresh: syncs (sends what is waiting, then fetches the server copy),
/// then runs the screen's own reload [then]. Offline, the sync only recounts and the
/// spinner ends at once. The child list should use [pullPhysics] so a short page can
/// still be pulled.
class PullRefresh extends ConsumerWidget {
  const PullRefresh({super.key = const Key('pull-refresh'), required this.child, this.then});
  final Widget child;
  final Future<void> Function()? then;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefreshIndicator(
        color: context.hx.brand,
        onRefresh: () async {
          await ref.read(hisabControllerProvider.notifier).syncNow();
          final reload = then;
          if (reload != null && context.mounted) await reload();
        },
        child: child,
      );
}

/// Lets a list be pulled even when its content is shorter than the screen.
const pullPhysics = AlwaysScrollableScrollPhysics();
