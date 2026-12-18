import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/ai/call_reader.dart';
import 'package:sanad/ai/gemini.dart';
import 'package:sanad/ai/need_reader.dart';
import 'package:sanad/domain/models.dart';
import 'package:sanad/domain/rules.dart';
import 'package:sanad/domain/triage.dart';

class _Fake implements CallParser {
  final CallDraft? answer;
  _Fake(this.answer);
  @override
  Future<CallDraft> parse(String text) async => answer ?? (throw const GeminiError('No signal'));
}

void main() {
  group('danger signs in the notes', () {
    test('one English line for each sign', () {
      const lines = {
        DangerSign.notBreathing: "he can't breathe properly",
        DangerSign.choking: 'baby is choking on rice',
        DangerSign.chestPain: 'father has chest pain',
        DangerSign.blueLips: 'her lips are turning blue',
        DangerSign.cantWake: 'grandma is unconscious',
        DangerSign.seizure: 'my son is having a fit',
        DangerSign.confused: 'he is suddenly confused',
        DangerSign.stroke: 'face drooping and speech slurred',
        DangerSign.bleeding: "leg cut, won't stop bleeding",
        DangerSign.injury: 'he fell from the roof',
        DangerSign.waterRising: 'we are trapped upstairs',
        DangerSign.sweptAway: 'a man was swept by the river',
        DangerSign.fire: 'the kitchen is on fire',
        DangerSign.collapse: 'the wall collapsed on him',
        DangerSign.liveWire: 'fallen wire in the water',
        DangerSign.swelling: 'her tongue is swollen after the sting',
        DangerSign.birth: 'my wife is in labour',
        DangerSign.selfHarm: 'he took too many pills, overdose',
      };
      expect(lines.keys.toSet(), DangerSign.values.toSet());
      for (final MapEntry(key: sign, value: line) in lines.entries) {
        expect(signsIn(line), contains(sign), reason: line);
      }
    });

    test('Malay and Arabic', () {
      expect(signsIn('ayah pengsan, air makin naik'), {DangerSign.cantWake, DangerSign.waterRising});
      expect(signsIn('mak sesak nafas dan sakit dada'), containsAll([DangerSign.notBreathing, DangerSign.chestPain]));
      expect(signsIn('rumah kebakaran, asap tebal'), {DangerSign.fire});
      expect(signsIn('أمي لا تتنفس'), {DangerSign.notBreathing});
      expect(signsIn('نحن محاصرون والمياه ترتفع'), {DangerSign.waterRising});
      expect(signsIn('أبي فاقد الوعي'), {DangerSign.cantWake});
    });

    test('a denied sign is not found', () {
      expect(signsIn('no fire, just need rice'), isEmpty);
      expect(signsIn('not trapped, water is going down'), isEmpty);
      expect(signsIn('tiada asap tebal, cuma perlu air'), isEmpty);
      expect(signsIn('لا يوجد دخان'), isEmpty);
      // The denial must be right before the sign.
      expect(signsIn('no food since morning, father is unconscious'), {DangerSign.cantWake});
    });

    test('everyday requests find no sign', () {
      for (final line in ['need food for 5 people', 'perlu air minuman untuk 3 orang', 'نحتاج طعاما لعائلة', 'car stuck? no, we need a lift to the clinic']) {
        expect(signsIn(line), isEmpty, reason: line);
      }
    });

    test('the rules also read the need', () {
      final d = const CallRules().read('mother is 80, water at waist level, trapped');
      expect(d.signs, {DangerSign.waterRising});
      expect(d.need.category, NeedCategory.rescue);
      expect(d.need.flags, contains(NeedFlag.elderly));
    });
  });

  group('questions', () {
    test('every kind of need has questions that end with the place', () {
      for (final c in NeedCategory.values) {
        final qs = questionsFor[c]!;
        expect(qs.length, greaterThanOrEqualTo(2), reason: c.name);
        expect(qs.last.id, 'where', reason: c.name);
        expect(qs.map((q) => q.id).toSet().length, qs.length, reason: c.name);
      }
    });

    test('a red answer ticks its sign; a yes can add a flag', () {
      expect(signsFromAnswers(NeedCategory.rescue, {'rising': Answer.yes}), {DangerSign.waterRising});
      expect(signsFromAnswers(NeedCategory.rescue, {'rising': Answer.unsure}), isEmpty);
      expect(signsFromAnswers(NeedCategory.medical, {'awake': Answer.no}), {DangerSign.cantWake});
      expect(signsFromAnswers(NeedCategory.medical, {'awake': Answer.yes}), isEmpty);
      expect(flagsFromAnswers(NeedCategory.transport, {'chair': Answer.yes}), {NeedFlag.disabled});
      expect(flagsFromAnswers(NeedCategory.transport, {'chair': Answer.no}), isEmpty);
    });

    test('a sign already found answers its question, but never over an answer', () {
      expect(answersFromSigns(NeedCategory.rescue, {DangerSign.waterRising}, {}), {'rising': Answer.yes});
      expect(answersFromSigns(NeedCategory.rescue, {DangerSign.waterRising}, {'rising': Answer.no}), {'rising': Answer.no});
      expect(answersFromSigns(NeedCategory.medical, {DangerSign.cantWake}, {}), {'awake': Answer.no});
    });
  });

  group('the plan', () {
    test('any sign means call 999', () {
      expect(outcomeOf({}), CallOutcome.post);
      expect(outcomeOf({DangerSign.fire}), CallOutcome.call999);
    });

    test('a request with a danger sign is always critical, and keeps its signs', () {
      final n = Need(
        id: 'n1',
        eventId: 'e1',
        category: NeedCategory.food,
        people: 1,
        flags: const {},
        lat: 2.2,
        lng: 102.2,
        note: '',
        phone: null,
        status: NeedStatus.open,
        createdById: 'u1',
        createdByName: 'Test',
        claimedById: null,
        claimedByName: null,
        createdAt: DateTime(2026, 12, 18),
        updatedAt: DateTime(2026, 12, 18),
        version: 1,
        history: const [],
        signs: const {DangerSign.cantWake},
      );
      final now = DateTime(2026, 12, 18);
      expect(urgencyOf(urgencyScore(n, now)), Urgency.critical);
      expect(urgencyScore(n, now), criticalScore);
      final back = Need.fromJson({
        ...n.toJson(),
        'signs': ['cantWake', 'dragons'],
      });
      expect(back.signs, {DangerSign.cantWake});
      expect(Need.fromJson(n.toJson()).signs, n.signs);
      expect(back.copyWith(status: NeedStatus.claimed).signs, n.signs);
      // Old saved requests have no signs.
      final old = n.toJson()..remove('signs');
      expect(Need.fromJson(old).signs, isEmpty);
    });

    test('urgency uses the board rules', () {
      expect(callUrgency(NeedCategory.rescue, 1, {NeedFlag.elderly}), Urgency.critical);
      expect(callUrgency(NeedCategory.food, 1, {}), Urgency.normal);
      expect(callUrgency(NeedCategory.water, 3, {NeedFlag.child}), Urgency.urgent);
    });

    test('the summary lists the answers and fits the note', () {
      final s = callSummary(
        category: NeedCategory.rescue,
        answers: {'rising': Answer.yes, 'higher': Answer.unsure, 'depth': 'chest', 'where': 'behind the surau'},
        tr: (s) => s,
      );
      expect(s, 'Water rising: yes. Water depth: chest. Place: behind the surau.');
      final withAi = callSummary(category: NeedCategory.rescue, answers: {'rising': Answer.no}, lead: '3 people on a roof', tr: (s) => s);
      expect(withAi, '3 people on a roof. Water rising: no.');
      final longLead = callSummary(category: NeedCategory.rescue, answers: {'rising': Answer.yes}, lead: 'y' * 150, tr: (s) => s);
      expect(longLead, '${'y' * 99}… Water rising: yes.');
      final long = callSummary(category: NeedCategory.other, answers: {'what': 'x' * 300}, tr: (s) => s);
      expect(long.length, 200);
      expect(long.endsWith('…'), isTrue);
    });
  });

  group('reading a call', () {
    const notes = 'ayah pengsan, air naik';

    test('with AI off, the rules answer', () async {
      final r = await readCall(notes, noAi: 'AI is off');
      expect(r.draft.signs, {DangerSign.cantWake, DangerSign.waterRising});
      expect(r.steps.last.state, ReadState.skipped);
      expect(r.byAi, isFalse);
    });

    test('Gemini adds signs and flags but never removes them', () async {
      final r = await readCall(
        notes,
        ai: _Fake(
          const CallDraft(
            signs: {DangerSign.injury},
            need: NeedDraft(category: NeedCategory.other, people: 2, flags: {NeedFlag.elderly}),
            line: 'Father fainted, water rising',
          ),
        ),
      );
      expect(r.draft.signs, {DangerSign.cantWake, DangerSign.waterRising, DangerSign.injury});
      expect(r.draft.need.category, NeedCategory.rescue, reason: 'Gemini said other, so the rules keep their kind');
      expect(r.draft.need.people, 2);
      expect(r.draft.need.flags, contains(NeedFlag.elderly));
      expect(r.draft.line, 'Father fainted, water rising');
      expect(r.byAi, isTrue);
    });

    test('when Gemini fails, the rules answer stays', () async {
      final r = await readCall(notes, ai: _Fake(null));
      expect(r.draft.signs, {DangerSign.cantWake, DangerSign.waterRising});
      expect(r.steps.last.state, ReadState.failed);
      expect(r.steps.last.note, 'No signal');
    });

    test("Gemini's answer is checked against the lists", () {
      final d = callDraftFromJson(
        jsonDecode('{"signs":["fire","dragons"],"category":"rescue","people":0,"flags":["child","tall"],"summary":"  Kitchen fire, 2 kids  "}')
            as Map<String, Object?>,
      );
      expect(d.signs, {DangerSign.fire});
      expect(d.need.category, NeedCategory.rescue);
      expect(d.need.people, isNull);
      expect(d.need.flags, {NeedFlag.child});
      expect(d.line, 'Kitchen fire, 2 kids');
    });
  });
}
