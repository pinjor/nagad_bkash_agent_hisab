import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/hisab_controller.dart';
import '../../core/ui/tokens.dart';
import '../../core/theme/hisab_palette.dart';

typedef _Alert = ({IconData icon, String title, String body, Color fg, Color bg});

/// What the bell lists: the same sync state the web's header suffix shows (Shell.tsx `link`),
/// spelled out. There are no push messages yet (ADR-0012).
List<_Alert> _alerts(HisabState s, HisabPalette p) => [
      if (!s.online)
        (
          icon: Icons.cloud_off_rounded,
          title: tr('shell.016'),
          body: tr('shell.017'),
          fg: p.danger,
          bg: p.moneyOutSoft,
        )
      else if (!s.serverOk)
        (
          icon: Icons.hourglass_bottom_rounded,
          title: tr('shell.018'),
          body: tr('shell.019'),
          fg: p.warn,
          bg: p.warnSoft,
        ),
      if (s.pending > 0)
        (
          icon: Icons.sync_rounded,
          title: tr('shell.020', {'p': s.pending}),
          body: tr('shell.021'),
          fg: p.warn,
          bg: p.warnSoft,
        ),
    ];

/// Top-bar bell. A red dot means something is waiting; a tap opens the list.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(hisabControllerProvider);
    final alert = _alerts(s, context.hx).isNotEmpty;
    return IconButton(
      key: const Key('bell'),
      tooltip: tr('shell.022'),
      style: IconButton.styleFrom(backgroundColor: context.hx.surface, fixedSize: const Size(42, 42)),
      onPressed: () => _open(context, ref),
      icon: Stack(clipBehavior: Clip.none, children: [
        Icon(Icons.notifications_none_rounded, size: 24, color: context.hx.ink),
        if (alert)
          Positioned(
            right: 1,
            top: 1,
            child: Container(
              key: const Key('bell-dot'),
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: context.hx.danger,
                shape: BoxShape.circle,
                border: Border.all(color: context.hx.surface, width: 1.5),
              ),
            ),
          ),
      ]),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        backgroundColor: context.hx.surface,
        barrierColor: context.hx.scrim,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => const _BellSheet(),
      );
}

class _BellSheet extends ConsumerWidget {
  const _BellSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(hisabControllerProvider);
    final alerts = _alerts(s, context.hx);
    return SingleChildScrollView(
      key: const Key('bell-sheet'),
      padding: const EdgeInsets.fromLTRB(Hx.s5, Hx.s2, Hx.s5, Hx.s5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: Hx.s4),
            decoration: BoxDecoration(color: context.hx.line, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        Text(tr('shell.022'), style: context.hx.heading),
        const SizedBox(height: Hx.s4),
        if (alerts.isEmpty)
          _AlertRow((
            icon: Icons.cloud_done_rounded,
            title: tr('shell.023'),
            body: tr('shell.024'),
            fg: context.hx.moneyIn,
            bg: context.hx.moneyInSoft,
          ))
        else
          for (final a in alerts) _AlertRow(a),
        if (s.online && s.pending > 0) ...[
          const SizedBox(height: Hx.s2),
          FilledButton.icon(
            key: const Key('bell-sync'),
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(hisabControllerProvider.notifier).syncNow();
            },
            icon: const Icon(Icons.cloud_upload_rounded, size: 20),
            label: Text(tr('shell.025')),
          ),
        ],
      ]),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow(this.a);
  final _Alert a;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Hx.s3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 20, backgroundColor: a.bg, child: Icon(a.icon, size: 20, color: a.fg)),
          const SizedBox(width: Hx.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.title, style: context.hx.bodyStrong),
              Text(a.body, style: context.hx.caption),
            ]),
          ),
        ]),
      );
}
