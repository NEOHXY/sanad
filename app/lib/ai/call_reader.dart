import '../domain/models.dart';
import '../domain/triage.dart';
import 'need_reader.dart';

/// What a reader found in a volunteer's notes of a phone call.
class CallDraft {
  /// Danger signs the notes mention. Never cleared by a later reader.
  final Set<DangerSign> signs;
  final NeedDraft need;

  /// A one-line summary for the board, from Gemini only.
  final String? line;
  const CallDraft({this.signs = const {}, this.need = const NeedDraft(), this.line});

  bool get isEmpty => signs.isEmpty && need.isEmpty;
}

abstract interface class CallParser {
  Future<CallDraft> parse(String text);
}

// ------------------------------------------------------------ rules

/// Words that point to each danger sign, in English, Malay and Arabic.
/// They only suggest a sign: the volunteer ticks or unticks it. Latin
/// patterns must start a word; Arabic ones may sit inside a word.
const _signCues = <DangerSign, List<String>>{
  DangerSign.notBreathing: [
    r'not breathing',
    r'stopped breathing',
    r"(can'?t|cannot|can not|hard to|struggling to|trouble) breath",
    r'gasping',
    r'(tak|tidak|x) (ber)?nafas',
    r'(susah|sukar|sesak|semput) (ber)?nafas',
    r'berhenti (ber)?nafas',
    r'tercungap',
    'لا يتنفس',
    'لا تتنفس',
    'توقف عن التنفس',
    'توقفت عن التنفس',
    'ضيق (في )?التنفس',
    'صعوبة (في )?التنفس',
  ],
  DangerSign.choking: [r'chok', r'tercekik', r'tersedak', 'يختنق', 'تختنق', 'اختناق'],
  DangerSign.chestPain: [
    r'chest (pain|tight|pressure|hurt)',
    r'pain in (the|his|her|my) chest',
    r'heart attack',
    r'sakit dada',
    r'dada (sakit|sesak|ketat)',
    r'serangan jantung',
    '[أا]لم (في |ب)الصدر',
    'نوبة قلبية',
    'أزمة قلبية',
  ],
  DangerSign.blueLips: [
    r'(lips?|face) (is |are |turning |gone |going )?(blue|grey|gray)',
    r'turning blue',
    r'bibir (jadi |menjadi |nampak )?(biru|kelabu)',
    r'muka (jadi |menjadi )?biru',
    'ازرقاق',
    r'شفا\S* زرق',
    r'شفت\S* زرق',
  ],
  DangerSign.cantWake: [
    r'unconscious',
    r"(won'?t|can'?t|cannot|not|doesn'?t) wak(e|ing)",
    r'passed out',
    r'unresponsive',
    r'not responding',
    r'pengsan',
    r'(tak|tidak) sedar',
    r'tidak bertindak balas',
    'فاقد الوعي',
    'فقد الوعي',
    'فقدان الوعي',
    'مغمى علي',
    '[أا]غمي علي',
    'لا يستيقظ',
    'لا تستيقظ',
    'لا يستجيب',
    'لا تستجيب',
  ],
  DangerSign.seizure: [r'seizure', r'fitting', r'having a fit', r'convuls', r'sawan', r'kejang', 'تشنج', 'نوب(ة|ات) صرع'],
  DangerSign.confused: [r'(suddenly|very|is|became|seems) confused', r'confusion', r'keliru', r'meracau', 'مرتبك', 'ارتباك', 'تشوش', 'هذيان'],
  DangerSign.stroke: [
    r'strok',
    r'face (is )?droop',
    r'slurred',
    r'(arm|leg|one side) (is |went |gone )?(weak|numb)',
    r'angin ahmar',
    r'muka (senget|herot)',
    r'lemah sebelah',
    r'cakap (tak|tidak) jelas',
    'سكتة دماغية',
    'جلطة دماغية',
    'تلعثم',
  ],
  DangerSign.bleeding: [
    r'(heavy|heavily|bad|badly|lots of|a lot of|severe) (bleed|blood)',
    r'bleeding (a lot|badly|heavily|non ?stop)',
    r"(won'?t|can'?t|doesn'?t|not) stop(ping)? bleed",
    r'blood everywhere',
    r'pendarahan (teruk|banyak)',
    r'berdarah (teruk|banyak)',
    r'darah (banyak|tak berhenti|tidak berhenti|mencurah)',
    r'banyak darah',
    'نزيف (حاد|شديد|قوي)',
    'نزيف كثير',
    'ينزف (بشدة|كثير)',
  ],
  DangerSign.injury: [
    r'(badly|seriously) (hurt|injured)',
    r'serious(ly)? injur',
    r'(fell|fallen) (from|off)',
    r'hit by a',
    r'broken (leg|arm|neck|back|bone|hip)',
    r'head injur',
    r'cedera (parah|teruk|serius)',
    r'jatuh dari',
    r'kemalangan',
    r'patah (kaki|tangan|tulang|leher|pinggang)',
    r'kepala (luka|berdarah|terhantuk)',
    '[إا]صابة (خطيرة|بالغة)',
    'سقط من',
    'سقطت من',
    '(?<!م)حادث',
  ],
  DangerSign.waterRising: [
    r'water (is )?(still )?rising',
    r'rising water',
    r'trapped',
    r'stuck (in|on|inside)',
    r"(can'?t|cannot) get out",
    r'air (semakin |makin |dah |masih )?naik',
    r'terperangkap',
    r'tersekat',
    r'terkandas',
    r'(tak|tidak|x) (boleh|dapat) keluar',
    'محاصر',
    'عالق',
    'المياه (ترتفع|تتزايد|في ارتفاع)',
    'ارتفاع (المياه|منسوب)',
  ],
  DangerSign.sweptAway: [r'swept', r'washed away', r'(strong|fast) current', r'fast[- ]flowing', r'hanyut', r'arus (deras|kuat)', 'جرف', 'تيار (قوي|سريع)'],
  DangerSign.fire: [
    r'fire',
    r'smoke',
    r'burning',
    r'flames?',
    r'kebakaran',
    r'terbakar',
    r'api (marak|besar|merebak)',
    r'ada api',
    r'asap (tebal|banyak)',
    'حريق',
    'حرائق',
    'دخان',
    'يحترق',
    'تحترق',
    'النار',
  ],
  DangerSign.collapse: [r'collaps', r'rubble', r'buried', r'caved? in', r'runtuh', r'tertimbus', 'انهيار', 'انهار', '[أا]نقاض', 'مدفون', 'تحت الركام'],
  DangerSign.liveWire: [
    r'(live|fallen|broken|loose) (electric )?wires?',
    r'electric shock',
    r'electrocut',
    r'(got|was|been) shocked',
    r'renjatan',
    r'kejutan elektrik',
    r'wayar (putus|jatuh|elektrik)',
    r'kabel (putus|jatuh)',
    'صعق',
    'سلك (كهرب|مقطوع|ساقط)',
    '[أا]سلاك (كهرب|مقطوعة|ساقطة)',
  ],
  DangerSign.swelling: [
    r'anaphyla',
    r'(lips?|tongue|throat|face) (is |are )?(swell|swollen|puff)',
    r'swollen (lips?|tongue|throat|face)',
    r'severe allerg',
    r'allergic reaction',
    r'(bibir|lidah|tekak|muka|kerongkong) (bengkak|membengkak)',
    r'bengkak (bibir|lidah|tekak|muka)',
    r'alahan (teruk|serius)',
    'تورم (الشفا|اللسان|الحلق|الوجه)',
    'حساسية (شديدة|مفرطة)',
  ],
  DangerSign.birth: [
    r'in labou?r',
    r'labou?r pains?',
    r'contractions',
    r'waters? (have |has )?broke',
    r'giving birth',
    r'baby (is )?coming',
    r'bersalin',
    r'beranak',
    r'air ketuban',
    r'kontraksi',
    'ولادة',
    'تلد',
    'المخاض',
    'الطلق',
  ],
  DangerSign.selfHarm: [
    r'suicid',
    r'kill (him|her|my|them)sel',
    r'end (his|her|my|their) (own )?life',
    r'overdose',
    r'took (all|too many|a lot of) (pills|tablets|medicine)',
    r'self[- ]?harm',
    r'bunuh diri',
    r'cederakan diri',
    r'telan ubat',
    'انتحار',
    'ينتحر',
    'تنتحر',
    'جرعة زائدة',
    '[إا]يذاء النفس',
  ],
};

/// "no smoke", "tiada api", "لا يوجد دخان": a word of denial just before the
/// match, with at most one word between.
final _denied = RegExp(
  r"(^|[\s,.;])(no|not|never|without|isn'?t|aren'?t|wasn'?t|tiada|takde|tak ada|tidak ada|bukan|لا|ليس|ليست|بدون|ما في)\s+(\S+\s+)?$",
  unicode: true,
);

bool _says(String text, String pattern) {
  for (final m in cuePattern(pattern).allMatches(text)) {
    final before = text.substring(m.start < 24 ? 0 : m.start - 24, m.start);
    if (!_denied.hasMatch(before)) return true;
  }
  return false;
}

/// The danger signs that the notes mention.
Set<DangerSign> signsIn(String notes) {
  final s = cleanText(notes);
  if (s.isEmpty) return const {};
  return {
    for (final MapEntry(key: sign, value: cues) in _signCues.entries)
      if (cues.any((p) => _says(s, p))) sign,
  };
}

/// Reads call notes with fixed word lists, on the phone, before any AI.
class CallRules implements CallParser {
  const CallRules();

  CallDraft read(String text) => CallDraft(signs: signsIn(text), need: const RuleParser().read(text));

  @override
  Future<CallDraft> parse(String text) async => read(text);
}

// ------------------------------------------------------------ the steps

/// One line of the visible step log for a call.
class CallStep {
  final String who;
  final ReadState state;
  final CallDraft? draft;
  final String? note;
  const CallStep(this.who, this.state, {this.draft, this.note});
}

class CallRead {
  final CallDraft draft;
  final List<CallStep> steps;
  final bool byAi;
  const CallRead(this.draft, this.steps, {this.byAi = false});
}

/// Reads the notes with the rules first, then with [ai] when there is one.
///
/// Danger signs and risk flags from both readers are kept: a reader may add
/// a warning but never take one away. The kind of need follows the same rule
/// as "Say it in words": Gemini's answer wins when it names one.
Future<CallRead> readCall(String text, {CallParser rules = const CallRules(), CallParser? ai, String? noAi}) async {
  final r = await rules.parse(text);
  final steps = [r.isEmpty ? const CallStep('On this phone', ReadState.failed, note: 'Found nothing') : CallStep('On this phone', ReadState.done, draft: r)];
  if (ai == null) {
    return CallRead(r, [...steps, CallStep('Gemini', ReadState.skipped, note: noAi ?? 'AI is off')]);
  }
  try {
    final g = await ai.parse(text);
    steps.add(CallStep('Gemini', ReadState.done, draft: g));
    final useRulesKind = (g.need.category == null || g.need.category == NeedCategory.other) && r.need.category != null;
    return CallRead(
      CallDraft(
        signs: {...r.signs, ...g.signs},
        need: NeedDraft(
          category: useRulesKind ? r.need.category : g.need.category,
          people: g.need.people ?? r.need.people,
          flags: {...r.need.flags, ...g.need.flags},
        ),
        line: g.line,
      ),
      steps,
      byAi: true,
    );
  } catch (e) {
    steps.add(CallStep('Gemini', ReadState.failed, note: e is ShortError ? e.short : 'No answer'));
    return CallRead(r, steps);
  }
}
