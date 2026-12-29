import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/ui/tokens.dart';
import '../../core/theme/hisab_palette.dart';

/// The installed version, e.g. `0.1.0 (1)`; '' when the platform can't say.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  } catch (_) {
    return '';
  }
});

/// The questions on the সাহায্য কেন্দ্র page: how the app works today.
List<(String, String)> get helpTopics => [
  (
    tr('settings.036'),
    tr('settings.037')
  ),
  (
    tr('settings.039'),
    tr('settings.040')
  ),
  (
    tr('settings.042'),
    tr('settings.043')
  ),
  (
    tr('settings.045'),
    tr('settings.046')
  ),
  (
    tr('settings.047'),
    tr('settings.048')
  ),
  (
    tr('settings.049'),
    tr('settings.050')
  ),
  (
    tr('settings.052'),
    tr('settings.053')
  ),
];

/// সাহায্য কেন্দ্র: common questions, each opens in place.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(tr('settings.054'), style: context.hx.heading),
      Material(
        color: context.hx.surface,
        borderRadius: Hx.surfaceRadius,
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < helpTopics.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: Key('help-$i'),
                tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedAlignment: Alignment.centerLeft,
                iconColor: context.hx.brand,
                collapsedIconColor: context.hx.inkSubtle,
                title: Text(helpTopics[i].$1, style: context.hx.bodyStrong.copyWith(fontWeight: FontWeight.w500)),
                children: [Text(helpTopics[i].$2, style: context.hx.body.copyWith(color: context.hx.inkMuted, fontSize: 15))],
              ),
            ),
          ],
        ]),
      ),
      Text(tr('settings.055'), style: context.hx.caption, textAlign: TextAlign.center),
    ],
  );
}

/// The Bangla summary of the privacy policy (docs/mobile/privacy-policy.md).
List<(String, String)> get privacyPoints => [
  (tr('settings.056'), tr('settings.057')),
  (tr('settings.058'), tr('settings.059')),
  (tr('settings.060'), tr('settings.061')),
  (tr('settings.062'), tr('settings.063')),
  (tr('settings.064'), tr('settings.065')),
  (tr('settings.066'), tr('settings.067')),
];

/// আইন ও গোপনীয়তা: the privacy summary, where the full policy lives, and the version.
class LegalPage extends ConsumerWidget {
  const LegalPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider).value ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(tr('settings.068'), style: context.hx.heading),
        Material(
          color: context.hx.surface,
          borderRadius: Hx.surfaceRadius,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
              for (final (head, text) in privacyPoints)
                Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
                  Text(head, style: context.hx.bodyStrong),
                  Text(text, style: context.hx.body.copyWith(color: context.hx.inkMuted, fontSize: 15)),
                ]),
            ]),
          ),
        ),
        Text(tr('settings.069'), style: context.hx.heading),
        Material(
          color: context.hx.surface,
          borderRadius: Hx.surfaceRadius,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText('hisab.apptriangle.com/privacy.html', style: TextStyle(fontSize: 15, color: context.hx.brand)),
          ),
        ),
        if (version.isNotEmpty)
          Text(tr('settings.070', {'version': version}), style: context.hx.caption, textAlign: TextAlign.center),
      ],
    );
  }
}
