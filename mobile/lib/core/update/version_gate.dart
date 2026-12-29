import '../l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../providers.dart';
import '../theme/hisab_palette.dart';

/// This build's number (pubspec `version: x.y.z+BUILD`).
final buildNumberProvider = FutureProvider<int>(
  (ref) async => int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0,
);

/// Asks `/api/app/version` once when online. Below `min_build`: a full screen that
/// blocks the app; below `latest_build`: a banner. Any failure never blocks.
class VersionGate extends ConsumerStatefulWidget {
  const VersionGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<VersionGate> createState() => _VersionGateState();
}

enum _Gate { none, banner, block }

class _VersionGateState extends ConsumerState<VersionGate> {
  _Gate _gate = _Gate.none;
  String _storeUrl = '';
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<bool>>(onlineProvider, (_, next) {
      if (next.value == true) _check();
    }, fireImmediately: true);
  }

  Future<void> _check() async {
    if (_asked) return;
    _asked = true;
    try {
      final build = await ref.read(buildNumberProvider.future);
      final AppVersion v = await ref.read(hisabApiProvider).appVersion();
      if (!mounted) return;
      setState(() {
        _storeUrl = v.storeUrl;
        _gate = build < v.minBuild
            ? _Gate.block
            : build < v.latestBuild
                ? _Gate.banner
                : _Gate.none;
      });
    } catch (_) {
      // never block the shop because the check failed
    }
  }

  Future<void> _open() async {
    final uri = Uri.tryParse(_storeUrl);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final button = FilledButton.icon(
      onPressed: _open,
      icon: const Icon(Icons.check),
      label: Text(tr('core.023')),
    );
    switch (_gate) {
      case _Gate.block:
        return Material(
          color: context.hx.background,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.system_update, size: 64, color: context.hx.primary),
                  const SizedBox(height: 16),
                  Text(tr('core.024'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),
                  button,
                ]),
              ),
            ),
          ),
        );
      case _Gate.banner:
        return Column(children: [
          Material(
            color: context.hx.secondary,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
                child: Row(children: [
                  Icon(Icons.refresh, color: context.hx.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tr('core.024'), style: const TextStyle(fontWeight: FontWeight.w600))),
                  button,
                ]),
              ),
            ),
          ),
          Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: widget.child)),
        ]);
      case _Gate.none:
        return widget.child;
    }
  }
}
