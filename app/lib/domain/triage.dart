import 'package:flutter/material.dart';

import 'models.dart';
import 'rules.dart';

/// "Take a call": a volunteer answers a phone call and Sanad walks them
/// through it. First rule out a true emergency, then find the need, ask the
/// right questions, and make a plan. All of it runs on the phone.
///
/// Sanad is not a medical tool. Any danger sign means "call 999 now".

/// Groups of danger signs, one tile each on the Safety step.
enum SignGroup {
  breathing('Breathing & heart', 'Breathing, choking, chest pain', Icons.air_rounded),
  awake('Awake & alert', 'Waking, fits, confusion, stroke', Icons.psychology_rounded),
  injury('Bleeding & injury', 'Heavy bleeding, serious injury', Icons.healing_rounded),
  around('Danger around them', 'Water, fire, collapse, wires', Icons.flood_rounded),
  other('Other signs', 'Swelling, birth, self-harm', Icons.emergency_rounded);

  const SignGroup(this.label, this.hint, this.icon);
  final String label;
  final String hint;
  final IconData icon;
}

/// Signs that mean "call 999 now".
///
/// The body signs follow the NHS 111 "Call 999 now" list
/// (https://111.nhs.uk/triage/check-its-not-an-emergency), read 2026-12-18,
/// plus blue lips from the NHS page on seriously ill children. The signs in
/// "Danger around them" are a design choice for floods, fires and collapse.
/// TODO verify: check the list with a Malaysian medic and with Bomba or APM.
enum DangerSign {
  notBreathing(SignGroup.breathing, 'Not breathing, or fighting for breath'),
  choking(SignGroup.breathing, 'Choking'),
  chestPain(SignGroup.breathing, 'Chest pain or pressure'),
  blueLips(SignGroup.breathing, 'Lips or face turning blue or grey'),
  cantWake(SignGroup.awake, 'Cannot be woken'),
  seizure(SignGroup.awake, 'Having a fit (seizure)'),
  confused(SignGroup.awake, 'Suddenly confused'),
  stroke(SignGroup.awake, 'Face drooping, arm weak or speech slurred'),
  bleeding(SignGroup.injury, 'Heavy bleeding'),
  injury(SignGroup.injury, 'Serious injury after a fall, crash or collapse'),
  waterRising(SignGroup.around, 'Trapped, or water rising'),
  sweptAway(SignGroup.around, 'In fast water, or swept away'),
  fire(SignGroup.around, 'Fire or thick smoke'),
  collapse(SignGroup.around, 'Building falling, or buried'),
  liveWire(SignGroup.around, 'Live wire or electric shock'),
  swelling(SignGroup.other, 'Lips, tongue or throat swelling fast'),
  birth(SignGroup.other, 'Giving birth, or waters broke'),
  selfHarm(SignGroup.other, 'Suicide attempt');

  const DangerSign(this.group, this.label);
  final SignGroup group;
  final String label;
}

enum Answer { yes, no, unsure }

/// One follow-up question for the volunteer to ask.
///
/// [tag] is the short form used in the summary ("Water rising: yes").
/// A yes/no question may point to a danger sign: answering [redIf] ticks it.
/// A yes may also add a risk flag ([flagIfYes]).
class Question {
  final String id;
  final String text;
  final String tag;
  final bool yesNo;
  final DangerSign? sign;
  final Answer redIf;
  final NeedFlag? flagIfYes;
  const Question(this.id, this.text, this.tag, {this.yesNo = false, this.sign, this.redIf = Answer.yes, this.flagIfYes});
}

const _where = Question('where', 'Where exactly? A landmark helps.', 'Place');

/// The questions for each kind of need, most important first. Every list
/// ends with the place, since the caller is not where the volunteer is.
const questionsFor = <NeedCategory, List<Question>>{
  NeedCategory.rescue: [
    Question('rising', 'Is the water still rising?', 'Water rising', yesNo: true, sign: DangerSign.waterRising),
    Question('higher', 'Can they get higher, like upstairs or the roof?', 'Can get higher', yesNo: true),
    Question('depth', 'How deep is the water?', 'Water depth'),
    _where,
  ],
  NeedCategory.medical: [
    Question('awake', 'Are they awake and talking?', 'Awake', yesNo: true, sign: DangerSign.cantWake, redIf: Answer.no),
    Question('meds', 'Do they have their medicine?', 'Has medicine', yesNo: true),
    Question('what', 'What happened?', 'What happened'),
    _where,
  ],
  NeedCategory.search: [
    Question('who', 'Name and age?', 'Missing'),
    Question('seen', 'Last seen where, and when?', 'Last seen'),
    Question('wearing', 'What were they wearing?', 'Wearing'),
    _where,
  ],
  NeedCategory.water: [
    Question('last', 'How long will their water last?', 'Water lasts'),
    Question('baby', 'Any babies or sick people?', 'Babies or sick', yesNo: true),
    _where,
  ],
  NeedCategory.food: [
    Question('last', 'How long will their food last?', 'Food lasts'),
    Question('milk', 'Do they need baby milk?', 'Baby milk', yesNo: true, flagIfYes: NeedFlag.child),
    _where,
  ],
  NeedCategory.shelter: [
    Question('safe', 'Is their home safe to stay in?', 'Home safe', yesNo: true),
    Question('centre', 'Can they get to a relief centre?', 'Can reach a centre', yesNo: true),
    _where,
  ],
  NeedCategory.power: [
    Question('device', 'Does anyone need power for a medical device?', 'Medical device', yesNo: true, flagIfYes: NeedFlag.medical),
    Question('wires', 'Any fallen wires near them?', 'Fallen wires', yesNo: true, sign: DangerSign.liveWire),
    _where,
  ],
  NeedCategory.transport: [
    Question('to', 'Where to, and by when?', 'Going to'),
    Question('chair', 'Do they use a wheelchair?', 'Wheelchair', yesNo: true, flagIfYes: NeedFlag.disabled),
    _where,
  ],
  NeedCategory.care: [
    Question('who', 'Who needs care?', 'Needs care'),
    Question('alone', 'Is anyone with them now?', 'Someone with them', yesNo: true),
    _where,
  ],
  NeedCategory.cleanup: [
    Question('what', 'What needs clearing?', 'To clear'),
    Question('blocked', 'Is it blocking a way out?', 'Blocks a way out', yesNo: true),
    _where,
  ],
  NeedCategory.other: [Question('what', 'What do they need?', 'Needs'), _where],
};

/// Danger signs that the answers point to.
Set<DangerSign> signsFromAnswers(NeedCategory? c, Map<String, Object> answers) => {
  for (final q in questionsFor[c] ?? const <Question>[])
    if (q.sign != null && answers[q.id] == q.redIf) q.sign!,
};

/// Risk flags that the answers add.
Set<NeedFlag> flagsFromAnswers(NeedCategory? c, Map<String, Object> answers) => {
  for (final q in questionsFor[c] ?? const <Question>[])
    if (q.flagIfYes != null && answers[q.id] == Answer.yes) q.flagIfYes!,
};

/// Fills in the yes/no answers that the danger signs already settle, so the
/// volunteer does not ask twice. Answers already given are kept.
Map<String, Object> answersFromSigns(NeedCategory? c, Set<DangerSign> signs, Map<String, Object> answers) => {
  ...answers,
  for (final q in questionsFor[c] ?? const <Question>[])
    if (q.sign != null && signs.contains(q.sign) && !answers.containsKey(q.id)) q.id: q.redIf,
};

/// What the plan says to do.
enum CallOutcome {
  /// A danger sign: call 999 now, then post to the board too.
  call999,

  /// Post to the Help board for a helper to take.
  post,
}

CallOutcome outcomeOf(Set<DangerSign> signs) => signs.isEmpty ? CallOutcome.post : CallOutcome.call999;

/// How urgent the request will be on the board when posted now, using the
/// same rules as the board.
Urgency callUrgency(NeedCategory c, int people, Set<NeedFlag> flags) => urgencyOf(
  urgencyScore(
    Need(
      id: '',
      eventId: '',
      category: c,
      people: people,
      flags: flags,
      lat: 0,
      lng: 0,
      note: '',
      phone: null,
      status: NeedStatus.open,
      createdById: '',
      createdByName: '',
      claimedById: null,
      claimedByName: null,
      createdAt: DateTime(2000),
      updatedAt: DateTime(2000),
      version: 1,
      history: const [],
    ),
    DateTime(2000),
  ),
);

/// One safety line for the caller, by kind of need. Plain, common advice;
/// nothing medical. TODO verify the wording with APM or Bomba.
const tipFor = <NeedCategory, String>{
  NeedCategory.rescue: 'Go to the highest safe place and stay there.',
  NeedCategory.medical: 'Keep their medicine and papers with them.',
  NeedCategory.search: 'Keep a recent photo of them ready.',
  NeedCategory.power: 'Keep away from fallen wires.',
};

/// The short note for the board, in the language the [tr] function gives:
/// a lead line (the AI's summary, or the caller's words) cut to 100
/// characters, then each answer, as in "Water rising: yes. Water depth:
/// chest. Place: near the mosque." Cut to [max], the board's note limit.
String callSummary({required NeedCategory? category, required Map<String, Object> answers, String? lead, required String Function(String) tr, int max = 200}) {
  final l = lead?.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '';
  final parts = <String>[
    if (l.isNotEmpty) _endStop(l.length <= 100 ? l : '${l.substring(0, 99).trimRight()}…'),
    for (final q in questionsFor[category] ?? const <Question>[])
      if (answers[q.id] case final a?)
        if (a is Answer && a != Answer.unsure)
          '${tr(q.tag)}: ${tr(a == Answer.yes ? 'yes' : 'no')}.'
        else if (a is String && a.trim().isNotEmpty)
          '${tr(q.tag)}: ${_endStop(a.trim())}',
  ];
  final s = parts.join(' ');
  return s.length <= max ? s : '${s.substring(0, max - 1).trimRight()}…';
}

String _endStop(String s) => RegExp(r'[.!?؟。…]$').hasMatch(s) ? s : '$s.';
