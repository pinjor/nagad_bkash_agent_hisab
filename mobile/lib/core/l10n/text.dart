// One message list for both clients (ADR-0026): src/i18n/messages.json, copied to messages.g.dart by
// `npm run messages`. The same rules as the web's src/i18n/text.ts.
import 'package:flutter/widgets.dart';

import '../money.dart';
import 'messages.g.dart';

/// bn: Bangla words and digits · bnEn: Bangla words, English digits · en: English words and digits.
enum Lang {
  bn('bn'),
  bnEn('bn-en'),
  en('en');

  const Lang(this.code);

  /// The code saved on the account and on the phone.
  final String code;
}

/// The language for a saved code, or null for none or an unknown one.
Lang? langFromCode(String? code) {
  for (final lang in Lang.values) {
    if (lang.code == code) return lang;
  }
  return null;
}

/// Digits follow the language.
Digits digitsOf(Lang lang) => lang == Lang.bn ? Digits.bn : Digits.en;

/// The account's language, or for one that never chose: the phone's digits (bn → bn, en → bn-en).
Lang langOf(String? lang, Digits digits) => langFromCode(lang) ?? (digits == Digits.en ? Lang.bnEn : Lang.bn);

final _placeholder = RegExp(r'\{(\w+)\}');

/// The text for [key] in [lang], with `{name}` placeholders filled. Numbers follow the language's digits.
String text(Lang lang, String key, [Map<String, Object> params = const {}]) {
  final entry = messages[key];
  if (entry == null) return key;
  final raw = lang == Lang.en ? entry['en'] : entry['bn'];
  final chosen = raw is String ? raw : (raw as Map<String, String>)[params['count'] == 1 ? 'one' : 'other']!;
  return chosen.replaceAllMapped(_placeholder, (m) {
    final value = params[m[1]!];
    if (value == null) return m[0]!;
    return value is num ? formatNumber(value, digitsOf(lang)) : '$value';
  });
}

/// The current ভাষা for the widgets below it (app.dart puts it above the router).
class HisabText extends InheritedWidget {
  const HisabText({super.key, required this.lang, required super.child});
  final Lang lang;

  @override
  bool updateShouldNotify(HisabText oldWidget) => lang != oldWidget.lang;
}

extension HisabTextX on BuildContext {
  /// The current ভাষা; Bangla outside the app (some tests).
  Lang get lang => dependOnInheritedWidgetOfExactType<HisabText>()?.lang ?? Lang.bn;

  /// The text for [key] in the current ভাষা (see [text]).
  String t(String key, [Map<String, Object> params = const {}]) => text(lang, key, params);
}
