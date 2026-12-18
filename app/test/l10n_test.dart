import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/domain/bulletins.dart';
import 'package:sanad/domain/models.dart';
import 'package:sanad/domain/rules.dart';
import 'package:sanad/domain/supplies.dart';
import 'package:sanad/domain/triage.dart';
import 'package:sanad/l10n/strings.dart';
import 'package:sanad/l10n/words.dart';
import 'package:sanad/ui/theme.dart';

final _slot = RegExp(r'\{\w+\}');
Set<String> _slots(String s) => {for (final m in _slot.allMatches(s)) m[0]!};

void main() {
  final source = [
    for (final f in Directory('lib').listSync(recursive: true))
      if (f is File && f.path.endsWith('.dart') && !f.path.contains('l10n')) f.readAsStringSync(),
  ].join('\n');
  final keys = {for (final w in words) w.$1};

  test('every t() string and option label has Malay and Arabic', () {
    final calls = RegExp(r"""\bt\(\s*(?:'((?:\\.|[^'\\])*)'|"((?:\\.|[^"\\])*)")""");
    final used = {
      for (final m in calls.allMatches(source)) (m[1] ?? m[2]!).replaceAll(r"\'", "'"),
      for (final v in CrisisGroup.values) v.label,
      for (final v in CrisisType.values) v.label,
      for (final v in NeedCategory.values) v.label,
      for (final v in NeedFlag.values) v.label,
      for (final v in Capability.values) v.label,
      for (final v in NeedStatus.values) v.label,
      for (final v in Role.values) v.label,
      for (final v in SupplyItem.values) ...[v.label, v.unit],
      for (final v in CentreKind.values) v.label,
      for (final v in MoveReason.values) v.label,
      for (final v in DonationStatus.values) v.label,
      for (final v in Level.values) v.label,
      for (final v in BulletinCategory.values) v.label,
      for (final v in Check.values) v.reason,
      for (final v in Urgency.values) urgencyLabel(v),
      for (final v in SignGroup.values) ...[v.label, v.hint],
      for (final v in DangerSign.values) v.label,
      for (final qs in questionsFor.values)
        for (final q in qs) ...[q.text, q.tag],
      ...tipFor.values,
      'yes',
      'no',
    };
    expect(used.length, greaterThan(400), reason: 'the scan for t() calls found too few');
    expect(used.difference(keys), isEmpty);
  });

  test('each row is unique, filled in, and keeps its {slots}', () {
    expect(keys.length, words.length);
    for (final (en, ms, ar) in words) {
      expect(ms.trim(), isNotEmpty, reason: en);
      expect(ar.trim(), isNotEmpty, reason: en);
      expect(_slots(ms), _slots(en), reason: en);
      expect(_slots(ar), _slots(en), reason: en);
    }
  });

  test('every row is still used somewhere in the app', () {
    final stale = [
      for (final k in keys)
        if (!source.contains("'${k.replaceAll("'", r"\'")}'") && !source.contains('"$k"')) k,
    ];
    expect(stale, isEmpty);
  });

  test('t() switches language and fills slots', () {
    addTearDown(() => lang = Lang.en);
    lang = Lang.ms;
    expect(t('{n} people', {'n': 3}), '3 orang');
    lang = Lang.ar;
    expect(t('Day {n}', {'n': 2}), 'اليوم 2');
    expect(t('not in the table'), 'not in the table');
    expect(t('Signed by {name}', {'name': 'Hamid B.'}), 'وقّعه \u2068Hamid B.\u2069');
    expect(listText(['أ', 'ب']), 'أ، ب');
    expect(ownDirection('Hafiz Z.'), '\u2068Hafiz Z.\u2069');
    lang = Lang.en;
    expect(ownDirection('Hafiz Z.'), 'Hafiz Z.');
  });
}
