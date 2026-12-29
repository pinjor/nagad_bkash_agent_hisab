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

/// The current person's language, for every widget and the plain functions they call (ADR-0026). [HisabText]
/// sets it; tests of logic code set it directly (and reset it after).
Lang currentLang = Lang.bn;

/// The text for [key] in the current language.
String tr(String key, [Map<String, Object> params = const {}]) => text(currentLang, key, params);

/// Sets [currentLang] for the app below it (app.dart puts it above the router). When the language changes it
/// rebuilds every widget below, const ones and open sheets too, so no screen is ever half-switched.
class HisabText extends StatefulWidget {
  const HisabText({super.key, required this.lang, required this.child});
  final Lang lang;
  final Widget child;

  @override
  State<HisabText> createState() => _HisabTextState();
}

class _HisabTextState extends State<HisabText> {
  @override
  void didUpdateWidget(HisabText old) {
    super.didUpdateWidget(old);
    if (old.lang == widget.lang) return;
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    currentLang = widget.lang;
    return _HisabTextScope(lang: widget.lang, child: widget.child);
  }
}

class _HisabTextScope extends InheritedWidget {
  const _HisabTextScope({required this.lang, required super.child});
  final Lang lang;

  @override
  bool updateShouldNotify(_HisabTextScope oldWidget) => lang != oldWidget.lang;
}

extension HisabTextX on BuildContext {
  /// The current ভাষা; Bangla outside the app (some tests).
  Lang get lang => dependOnInheritedWidgetOfExactType<_HisabTextScope>()?.lang ?? Lang.bn;

  /// The text for [key] in the current ভাষা (see [text]).
  String t(String key, [Map<String, Object> params = const {}]) => text(lang, key, params);
}
