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
const helpTopics = [
  (
    'নতুন হিসাব কীভাবে লিখব?',
    'নিচের সবুজ + বোতাম চাপুন। টাকা ঢুকেছে বা বের হয়েছে বেছে নিন, টাকার পরিমাণ লিখুন, পকেট বেছে নিন। '
        'তারপর পরবর্তী চাপুন, মিলিয়ে দেখে সেভ করুন। ভুল থাকলে পেছনে চেপে ঠিক করুন।'
  ),
  (
    'ইন্টারনেট না থাকলে কী হবে?',
    'হিসাব ফোনে জমা থাকে, কিছু হারায় না। ওপরে "ফোনে" লেখা দেখাবে। ইন্টারনেট এলে নিজে থেকেই সার্ভারে যাবে। '
        'ওই লেখাটি চাপলে এখনই পাঠানোর চেষ্টা করে।'
  ),
  (
    'ধার কীভাবে লিখব?',
    'খাতা খুলে নতুন লিখি চাপুন। ধার দিয়েছি বা ধার নিয়েছি বেছে নিন, নাম বেছে নিন বা নতুন নাম যোগ করুন, '
        'পরিমাণ আর ফেরতের দিন লিখে সেভ করুন।'
  ),
  (
    'ধার ফেরত কীভাবে লিখব?',
    'খাতায় মানুষটির নাম খুলুন। মালিক সেখান থেকে ফেরত লিখতে পারেন।'
  ),
  (
    'হোমে টাকার অঙ্ক দেখা যাচ্ছে না কেন?',
    'পাশের মানুষ যেন না দেখে, তাই অঙ্ক লুকানো থাকে। সবুজ কার্ডে চাপলে দেখাবে, আবার চাপলে লুকাবে।'
  ),
  (
    'পিন ভুলে গেলে কী করব?',
    'কর্মচারী হলে মালিককে বলুন। মালিক কর্মচারী পাতা থেকে আপনার পিন দেখতে ও বদলাতে পারেন। '
        'পিন জানা থাকলে প্রোফাইল সেটিংস থেকে নিজেই রিসেট করতে পারেন।'
  ),
  (
    'ইংরেজি সংখ্যা চাই',
    'সেটিংসের সংখ্যা অংশে English বেছে নিন। টাকার অঙ্ক ইংরেজি সংখ্যায় দেখাবে।'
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
      Text('প্রায়ই যা জানতে চান', style: context.hx.heading),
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
      Text('আর কিছু জানতে দোকানের মালিকের সাথে কথা বলুন।', style: context.hx.caption, textAlign: TextAlign.center),
    ],
  );
}

/// The Bangla summary of the privacy policy (docs/mobile/privacy-policy.md).
const privacyPoints = [
  ('এটা কী', 'আমার হিসাব ও HISAB360 একটি দোকানের নিজের হিসাবের খাতা। এটি টাকা পাঠায় না, আর বিকাশ, নগদ, রকেট বা কোনো ব্যাংকের সাথে যুক্ত নয়।'),
  ('আমরা যা রাখি', 'মালিক ও কর্মচারীর নাম, ফোন আর পিন। দোকান যা লেখে: টাকার পরিমাণ, হিসাবের ধরন, পকেট, সময়, কে লিখেছে। আর খাতার মানুষের নাম ও ফোন।'),
  ('যা রাখি না', 'অবস্থান, কন্টাক্ট, ছবি বা বিজ্ঞাপনের কোনো তথ্য নেওয়া হয় না। অ্যাপে কোনো বিজ্ঞাপন বা ট্র্যাকিং নেই।'),
  ('তথ্য কোথায় থাকে', 'দোকানের নিজের সার্ভারে (HTTPS দিয়ে), আর অফলাইনে চালানোর জন্য এই ফোনে। লগ আউট করলে ফোন থেকে লগইন মুছে যায়।'),
  ('শেয়ার', 'আমরা কারো সাথে তথ্য শেয়ার বা বিক্রি করি না। শুধু দোকানের মালিক ও কর্মচারীরা দেখতে পান।'),
  ('তথ্য মুছতে', 'দোকানের মালিকের সাথে যোগাযোগ করুন। অ্যাপ মুছে ফেললে এই ফোনের কপিও মুছে যায়।'),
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
        Text('গোপনীয়তা নীতি', style: context.hx.heading),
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
        Text('পুরো নীতি', style: context.hx.heading),
        Material(
          color: context.hx.surface,
          borderRadius: Hx.surfaceRadius,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText('hisab.apptriangle.com/privacy.html', style: TextStyle(fontSize: 15, color: context.hx.brand)),
          ),
        ),
        if (version.isNotEmpty)
          Text('HISAB360 · সংস্করণ $version', style: context.hx.caption, textAlign: TextAlign.center),
      ],
    );
  }
}
