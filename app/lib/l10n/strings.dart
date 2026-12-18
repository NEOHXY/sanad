import 'package:flutter/widgets.dart';

import 'words.dart';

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
/// In Arabic a filled-in name or place keeps its own direction, so "Hamid B."
/// does not lose its full stop to the other side.
String t(String en, [Map<String, Object?> args = const {}]) {
  var s = switch (lang) {
    Lang.en => en,
    Lang.ms => _ms[en] ?? en,
    Lang.ar => _ar[en] ?? en,
  };
  args.forEach((k, v) => s = s.replaceAll('{$k}', v is String ? ownDirection(v) : '$v'));
  return s;
}

/// Text people typed (a name, a place) keeps its own reading direction inside
/// Arabic, so "Hamid B." does not show as ".Hamid B".
String ownDirection(String s) => lang.rtl ? '\u2068$s\u2069' : s;

/// "a, b, c" with the comma of the current language.
String listText(Iterable<String> items) => items.join(lang == Lang.ar ? '، ' : ', ');

final _ms = {for (final w in words) w.$1: w.$2};
final _ar = {for (final w in words) w.$1: w.$3};
