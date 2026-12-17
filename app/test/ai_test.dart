import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/ai/gemini.dart';
import 'package:sanad/ai/need_reader.dart';
import 'package:sanad/domain/bulletins.dart';
import 'package:sanad/domain/models.dart';
import 'package:sanad/l10n/strings.dart';

const rules = RuleParser();

/// A Gemini reply whose text is [answer] as JSON.
String reply(Object answer) => jsonEncode({
  'candidates': [
    {
      'content': {
        'parts': [
          {'text': jsonEncode(answer)},
        ],
      },
    },
  ],
});

class _FixedParser implements NeedParser {
  final NeedDraft? draft;
  final Object? error;
  const _FixedParser({this.draft, this.error});
  @override
  Future<NeedDraft> parse(String text) async {
    if (error != null) throw error!;
    return draft!;
  }
}

Bulletin bulletin(String id, String title, String body, {String area = 'Kampung Rimbun'}) {
  final at = DateTime(2026, 12, 17, 9);
  return Bulletin(
    id: id,
    eventId: 'e1',
    categoryName: BulletinCategory.roadClosed.name,
    title: title,
    body: body,
    area: area,
    createdAt: at,
    expiresAt: at.add(const Duration(hours: 12)),
    supersedes: null,
    cert: null,
    signerKey: 'k',
    signature: 's',
    receivedAt: at,
    via: 'test',
  );
}

void main() {
  group('rules on the phone', () {
    test("the plan's Malay example: Rescue, 1 person, elderly, can't walk", () {
      final d = rules.read('mak saya 80 tahun tak boleh jalan air paras lutut');
      expect(d.category, NeedCategory.rescue);
      expect(d.people, 1);
      expect(d.flags, {NeedFlag.elderly, NeedFlag.disabled});
    });

    test('the same in English', () {
      final d = rules.read("My mother is 80, can't walk, water at knee level");
      expect(d.category, NeedCategory.rescue);
      expect(d.people, 1);
      expect(d.flags, {NeedFlag.elderly, NeedFlag.disabled});
    });

    test('the same in Arabic', () {
      final d = rules.read('أمي مسنة لا تستطيع المشي والمياه ترتفع');
      expect(d.category, NeedCategory.rescue);
      expect(d.people, 1);
      expect(d.flags, {NeedFlag.elderly, NeedFlag.disabled});
    });

    test('a family count wins over family words', () {
      final d = rules.read('Family of 5 trapped on roof, baby has fever');
      expect(d.category, NeedCategory.rescue);
      expect(d.people, 5);
      expect(d.flags, contains(NeedFlag.child));
    });

    test('counts are added up', () {
      expect(rules.read('2 adults and 3 kids need food').people, 5);
      expect(rules.read('kami 4 orang, tiada makanan').people, 4);
      expect(rules.read('three of us need a ride to hospital').people, 3);
    });

    test('ages are not counts', () {
      final d = rules.read('atuk 75 tahun, darah tinggi, perlukan ubat');
      expect(d.category, NeedCategory.medical);
      expect(d.people, 1);
      expect(d.flags, {NeedFlag.elderly, NeedFlag.medical});
    });

    test('a young age marks a child', () {
      final d = rules.read('my son is 5 and has a high fever');
      expect(d.category, NeedCategory.medical);
      expect(d.flags, contains(NeedFlag.child));
    });

    test('kinds of need', () {
      expect(rules.read('need drinking water for 3 kids').category, NeedCategory.water);
      expect(rules.read('anak saya hilang sejak pagi').category, NeedCategory.search);
      expect(rules.read('nenek tinggal seorang, tolong jaga').category, NeedCategory.care);
      expect(rules.read('rumah penuh lumpur, perlu bantuan cuci').category, NeedCategory.cleanup);
      expect(rules.read('no electricity, need a generator for oxygen machine').category, isNot(NeedCategory.rescue));
      expect(rules.read('rumah roboh, perlu tempat tinggal').category, NeedCategory.shelter);
    });

    test('word starts matter: kidney is not a kid, mudah is not mud', () {
      expect(rules.read('dialysis for kidney').flags, isNot(contains(NeedFlag.child)));
      expect(rules.read('tak mudah nak keluar').category, isNot(NeedCategory.cleanup));
    });

    test('nothing found', () {
      expect(rules.read('hello').isEmpty, isTrue);
      expect(rules.read('   ').isEmpty, isTrue);
    });
  });

  group('the step log', () {
    test('rules only when AI is off', () async {
      final r = await readNeed('water at knee level, 2 people', noAi: 'AI is off');
      expect(r.draft.category, NeedCategory.rescue);
      expect(r.byAi, isFalse);
      expect(r.steps.map((s) => (s.who, s.state)), [('On this phone', ReadState.done), ('Gemini', ReadState.skipped)]);
      expect(r.steps.last.note, 'AI is off');
    });

    test("Gemini's answer is used when it has one", () async {
      final r = await readNeed(
        'mak saya tak sihat',
        ai: const _FixedParser(
          draft: NeedDraft(category: NeedCategory.medical, people: 1, flags: {NeedFlag.elderly}),
        ),
      );
      expect(r.byAi, isTrue);
      expect(r.draft.category, NeedCategory.medical);
      expect(r.draft.flags, {NeedFlag.elderly});
    });

    test("the rules' kind is kept when Gemini says other", () async {
      final r = await readNeed(
        'trapped on the roof',
        ai: const _FixedParser(draft: NeedDraft(category: NeedCategory.other, people: 2)),
      );
      expect(r.draft.category, NeedCategory.rescue);
      expect(r.draft.people, 2);
    });

    test('when Gemini fails, the rules answer and the log says why', () async {
      final r = await readNeed('trapped on the roof', ai: const _FixedParser(error: GeminiError('Key not valid', status: 400)));
      expect(r.draft.category, NeedCategory.rescue);
      expect(r.byAi, isFalse);
      expect(r.steps.last.state, ReadState.failed);
      expect(r.steps.last.note, 'Key not valid');
    });
  });

  group('Gemini client', () {
    final calls = <(Uri, Map<String, String>, Map<String, Object?>)>[];
    late List<(int, String)> answers;

    setUp(() {
      calls.clear();
      geminiPost = (url, headers, body, timeout) async {
        calls.add((url, headers, (jsonDecode(body) as Map).cast<String, Object?>()));
        return answers.removeAt(0);
      };
    });

    test('sends the key in a header, never in the URL, and asks for JSON', () async {
      answers = [
        (
          200,
          reply({
            'category': 'rescue',
            'people': 1,
            'flags': ['elderly', 'disabled'],
          }),
        ),
      ];
      final d = await const GeminiParser(Gemini('test-key-not-real', model: 'm1')).parse('mak saya 80 tahun');
      expect(d.category, NeedCategory.rescue);
      expect(d.flags, {NeedFlag.elderly, NeedFlag.disabled});
      final (url, headers, body) = calls.single;
      expect(url.toString(), 'https://generativelanguage.googleapis.com/v1beta/models/m1:generateContent');
      expect(url.query, isEmpty);
      expect(headers['x-goog-api-key'], 'test-key-not-real');
      final config = body['generationConfig'] as Map;
      expect(config['responseMimeType'], 'application/json');
      expect(((config['responseSchema'] as Map)['properties'] as Map).keys, containsAll(['category', 'people', 'flags']));
    });

    test('a busy model is tried once on the lighter one', () async {
      answers = [
        (503, '{"error":{"message":"overloaded"}}'),
        (200, reply({'category': 'food', 'people': 3, 'flags': <String>[]})),
      ];
      final d = await const GeminiParser(Gemini('k', model: 'm1')).parse('3 of us hungry');
      expect(d.category, NeedCategory.food);
      expect(calls.map((c) => c.$1.pathSegments.last), ['m1:generateContent', '$geminiBackupModel:generateContent']);
    });

    test('errors become short reasons', () async {
      Future<String> why(int code, String body) async {
        answers = [(code, body), (code, body)];
        try {
          await const Gemini('k', model: 'm1').ask(system: 's', user: 'u', schema: const {});
          return 'no error';
        } on GeminiError catch (e) {
          return e.short;
        }
      }

      expect(await why(400, '{"error":{"message":"API key not valid. Please pass a valid API key."}}'), 'Key not valid');
      expect(await why(403, '{}'), 'Key not allowed');
      expect(await why(429, '{}'), 'Out of quota, try later');
      expect(await why(200, 'not json'), 'Unclear answer');
    });

    test('no signal and timeouts are short reasons too', () async {
      geminiPost = (u, h, b, t) async => throw const SocketException('down');
      expect(() => const Gemini('k').ask(system: 's', user: 'u', schema: const {}), throwsA(isA<GeminiError>().having((e) => e.short, 'short', 'No signal')));
      geminiPost = (u, h, b, t) async => throw TimeoutException('slow');
      expect(
        () => const Gemini('k').ask(system: 's', user: 'u', schema: const {}),
        throwsA(isA<GeminiError>().having((e) => e.short, 'short', 'No answer, try again')),
      );
    });

    test('made-up kinds and flags are dropped', () {
      final d = draftFromJson({
        'category': 'teleport',
        'people': 500,
        'flags': ['elderly', 'wizard'],
      });
      expect(d.category, isNull);
      expect(d.people, 99);
      expect(d.flags, {NeedFlag.elderly});
      expect(draftFromJson({'category': 'water', 'people': 0, 'flags': null}).people, isNull);
    });

    test('summary: sends the updates and keeps at most three lines', () async {
      answers = [
        (
          200,
          reply({
            'lines': ['Jambatan Rimbun is closed.', 'Shelter open at SK hall.', 'Water still rising.', 'A fourth line.'],
          }),
        ),
      ];
      final now = DateTime(2026, 12, 17, 11);
      final list = [bulletin('b1', 'Jambatan Rimbun closed', 'Use the Jalan Seri road.')];
      final lines = await sumUp(const Gemini('k', model: 'm1'), list, Lang.ms, now);
      expect(lines, hasLength(3));
      final body = calls.single.$3;
      final user = (((body['contents'] as List).first as Map)['parts'] as List).first as Map;
      expect(user['text'], contains('Jambatan Rimbun closed'));
      expect(user['text'], contains('2 h ago'));
      final system = (((body['system_instruction'] as Map)['parts'] as List).first as Map)['text'] as String;
      expect(system, contains('Malay'));
    });
  });
}
