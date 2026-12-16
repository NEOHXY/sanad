import 'package:flutter/widgets.dart';

import 'ar.dart';
import 'ms.dart';

/// UI languages. English is the source; Malay and Arabic look strings up by
/// their English text and fall back to English when a line is missing.
enum Lang {
  en('English', Locale('en')),
  ms('Bahasa Melayu', Locale('ms')),
  ar('العربية', Locale('ar'));

  const Lang(this.label, this.locale);
  final String label;
  final Locale locale;

  bool get rtl => this == ar;
}

/// The language in use. Set by the store; the whole app rebuilds on change.
Lang lang = Lang.en;

/// Translates [en] into the current language and fills `{name}` slots.
String t(String en, [Map<String, Object?> args = const {}]) {
  var s = switch (lang) {
    Lang.en => en,
    Lang.ms => ms[en] ?? en,
    Lang.ar => ar[en] ?? en,
  };
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}
