import '../domain/models.dart';

/// What a reader found in a typed request for help. Null means not found.
class NeedDraft {
  final NeedCategory? category;
  final int? people;
  final Set<NeedFlag> flags;
  const NeedDraft({this.category, this.people, this.flags = const {}});

  bool get isEmpty => category == null && people == null && flags.isEmpty;

  @override
  String toString() => 'NeedDraft(${category?.name}, $people, ${flags.map((f) => f.name).join('+')})';
}

/// The one small interface every reader sits behind: the rules on this phone,
/// or Gemini. The form never depends on which one answered.
abstract interface class NeedParser {
  Future<NeedDraft> parse(String text);
}

// ------------------------------------------------------------ rules

/// A pattern and how strongly it points to a kind of need. Patterns that
/// start with a Latin letter must start a word; Arabic ones may sit inside a
/// word, since Arabic joins prefixes such as "al-" and "wa-".
typedef _Cue = (String, int);

const _cues = <NeedCategory, List<_Cue>>{
  NeedCategory.rescue: [
    (r'trap', 3),
    (r'stuck', 3),
    (r'rescu', 3),
    (r'strand', 3),
    (r"can'?t get out", 3),
    (r'cannot get out', 3),
    (r'water (is )?rising', 3),
    (r'rising water', 3),
    (r'on (the |our |a )?roof', 3),
    (r'swept', 3),
    (r'drown', 3),
    (r'water[^.!?]{0,20}(knee|waist|chest|neck|thigh)', 3),
    (r'(knee|waist|chest|neck|thigh)[ -]?(level|deep|high)', 3),
    (r'need (a )?boat', 3),
    (r'buried', 3),
    (r'under (the )?rubble', 3),
    (r'collaps', 2),
    (r'on fire', 2),
    (r'evacuat', 2),
    (r'terperangkap', 3),
    (r'tersekat', 3),
    (r'terkandas', 3),
    (r'selamatkan', 3),
    (r'tolong keluarkan', 3),
    (r'(tak|tidak|x) (boleh|dapat) keluar', 3),
    (r'air (semakin |makin |dah )?naik', 3),
    (r'paras (lutut|pinggang|dada|leher|peha)', 3),
    (r'air[^.!?]{0,15}(lutut|pinggang|dada|leher|peha)', 3),
    (r'(atas|naik) bumbung', 3),
    (r'hanyut', 3),
    (r'lemas', 3),
    (r'perlu(kan)? bot', 3),
    (r'tertimbus', 3),
    (r'runtuh', 2),
    (r'terbakar', 2),
    (r'pindahkan', 2),
    ('إنقاذ', 3),
    ('محاصر', 3),
    ('عالق', 3),
    ('غرق', 3),
    ('ترتفع', 3),
    ('السطح', 3),
    ('تحت الأنقاض', 3),
  ],
  NeedCategory.medical: [
    (r'injur', 3),
    (r'hurt', 3),
    (r'bleed', 3),
    (r'broken (leg|arm|bone|hand)', 3),
    (r'fractur', 3),
    (r'unconscious', 3),
    (r'faint', 3),
    (r'heart attack', 3),
    (r'seizure', 3),
    (r'chest pain', 3),
    (r"can'?t breathe", 3),
    (r'insulin', 3),
    (r'dialysis', 3),
    (r'oxygen', 3),
    (r'medicine', 3),
    (r'medic', 2),
    (r'doctor', 3),
    (r'ambulance', 3),
    (r'snake ?bite', 3),
    (r'fever', 2),
    (r'sick', 2),
    (r'asthma', 2),
    (r'burn', 2),
    (r'diarr', 2),
    (r'pengsan', 3),
    (r'sawan', 3),
    (r'sakit dada', 3),
    (r'sesak nafas', 3),
    (r'susah (nak )?bernafas', 3),
    (r'dialisis', 3),
    (r'oksigen', 3),
    (r'doktor', 3),
    (r'ubat', 3),
    (r'cedera', 3),
    (r'luka', 3),
    (r'berdarah', 3),
    (r'patah', 3),
    (r'ambulan', 3),
    (r'dipatuk ular', 3),
    (r'demam', 2),
    (r'sakit', 2),
    (r'asma', 2),
    (r'melecur', 2),
    (r'cirit', 2),
    ('دواء', 3),
    ('مريض', 3),
    ('جريح', 3),
    ('إسعاف', 3),
    ('نزيف', 3),
    ('طبيب', 3),
  ],
  NeedCategory.search: [
    (r'missing', 3),
    (r'lost (my|our|a)', 3),
    (r"can'?t find", 3),
    (r'last seen', 3),
    (r'hilang', 3),
    (r'(tak|tidak|x) jumpa', 3),
    (r'mencari', 2),
    (r'dilihat', 2),
    ('مفقود', 3),
    ('ضائع', 3),
  ],
  NeedCategory.water: [
    (r'drinking water', 2),
    (r'clean water', 2),
    (r'bottled water', 2),
    (r'no water', 2),
    (r'need water', 2),
    (r'thirst', 2),
    (r'air (minum|bersih|botol)', 2),
    (r'(tiada|takde|tak ada|tiada bekalan) air', 2),
    (r'kehabisan air', 2),
    (r'dahaga', 2),
    ('مياه الشرب', 2),
    ('ماء للشرب', 2),
    ('عطش', 2),
  ],
  NeedCategory.food: [
    (r'food', 2),
    (r'hungry', 2),
    (r'starv', 2),
    (r'nothing to eat', 2),
    (r'rice\b', 2),
    (r'meal', 2),
    (r'formula', 2),
    (r'milk', 2),
    (r'makan', 2),
    (r'lapar', 2),
    (r'beras', 2),
    (r'susu', 2),
    ('طعام', 2),
    ('أكل', 2),
    ('جوع', 2),
    ('حليب', 2),
  ],
  NeedCategory.shelter: [
    (r'shelter', 2),
    (r'place to (stay|sleep)', 2),
    (r'nowhere to (stay|sleep|go)', 2),
    (r'homeless', 2),
    (r'tents?\b', 2),
    (r'blanket', 2),
    (r'tempat (tinggal|tidur|berteduh)', 2),
    (r'rumah (roboh|musnah|rosak)', 2),
    (r'pusat pemindahan', 2),
    (r'pps\b', 2),
    (r'khemah', 2),
    (r'selimut', 2),
    ('مأوى', 2),
    ('خيمة', 2),
    ('بطانية', 2),
  ],
  NeedCategory.power: [
    (r'power', 2),
    (r'electric', 2),
    (r'blackout', 2),
    (r'generator', 2),
    (r'charg', 2),
    (r'elektrik', 2),
    (r'letrik', 2),
    (r'janakuasa', 2),
    (r'genset', 2),
    (r'cas (telefon|phone|fon)', 2),
    (r'gelap', 1),
    ('كهرباء', 2),
    ('مولد', 2),
  ],
  NeedCategory.transport: [
    (r'transport', 2),
    (r'ride\b', 2),
    (r'lift to', 2),
    (r'drive (me|us|him|her|them)', 2),
    (r'take (me|us|him|her|them) to', 2),
    (r'to (the )?hospital', 2),
    (r'(ke|pergi) hospital', 2),
    (r'hantar', 2),
    (r'pengangkutan', 2),
    (r'kenderaan', 2),
    ('نقل', 2),
    ('مستشفى', 2),
  ],
  NeedCategory.care: [
    (r'alone', 2),
    (r'lonely', 2),
    (r'look after', 2),
    (r'check on', 2),
    (r'bedridden', 2),
    (r'care', 2),
    (r'tinggal (seorang|sendiri|sorang)', 2),
    (r'seorang diri', 2),
    (r'terlantar', 2),
    (r'jaga', 2),
    (r'tengok(kan)?', 1),
    ('رعاية', 2),
    ('وحيد', 2),
    ('وحده', 2),
    ('وحدها', 2),
  ],
  NeedCategory.cleanup: [
    (r'clean', 1),
    (r'mud(dy)?\b', 2),
    (r'debris', 2),
    (r'rubbish', 2),
    (r'fallen tree', 2),
    (r'tree fell', 2),
    (r'lumpur', 2),
    (r'bersih', 1),
    (r'cuci', 2),
    (r'sampah', 2),
    (r'pokok tumbang', 2),
    ('تنظيف', 2),
    ('طين', 2),
  ],
};

const _flagCues = <NeedFlag, List<String>>{
  NeedFlag.elderly: [
    r'elderly',
    r'old (man|woman|lady|folks?|people|father|mother|couple)',
    r'senior',
    r'grand(ma|pa|mother|father|parent)',
    r'warga emas',
    r'tua\b',
    r'nenek',
    r'atuk',
    r'opah',
    r'orang tua',
    'مسن',
    'عجوز',
    'جدتي',
    'جدي',
  ],
  NeedFlag.disabled: [
    r'wheelchair',
    r"can'?t walk",
    r'cannot walk',
    r'unable to walk',
    r'disab',
    r'paralys',
    r'bedridden',
    r'blind',
    r'deaf',
    r'crutch',
    r'kerusi roda',
    r'(tak|tidak|x) (boleh|dapat|larat|mampu) (berjalan|jalan)',
    r'lumpuh',
    r'oku\b',
    r'terlantar',
    r'buta',
    r'pekak',
    r'tongkat',
    'معاق',
    'إعاقة',
    'كرسي متحرك',
    'لا يستطيع المشي',
    'لا تستطيع المشي',
    'مشلول',
  ],
  NeedFlag.pregnant: [r'pregnan', r'expecting', r'in labou?r', r'contraction', r'mengandung', r'hamil', r'bersalin', 'حامل', 'ولادة'],
  NeedFlag.child: [r'bab(y|ies)', r'infant', r'toddler', r'child', r'kids?\b', r'newborn', r'bayi', r'anak kecil', r'budak', r'kanak', 'طفل', 'أطفال', 'رضيع'],
  NeedFlag.medical: [
    r'insulin',
    r'dialys',
    r'dialisis',
    r'oxygen',
    r'oksigen',
    r'diabet',
    r'kencing manis',
    r'asthma',
    r'asma',
    r'heart',
    r'jantung',
    r'darah tinggi',
    r'high blood',
    r'chemo',
    r'kemo',
    r'epilep',
    r'sawan',
    r'cancer',
    r'kanser',
    r'stroke',
    r'sick',
    r'sakit',
    'سكري',
    'ربو',
    'مريض',
    'غسيل الكلى',
  ],
};

/// Words for one person, counted when the text gives no number:
/// "mak saya" is one, "mak ayah" two, "my parents" two.
const _persons = [
  r'mother',
  r'mom',
  r'mum',
  r'father',
  r'dad',
  r'grand(ma|pa|mother|father)',
  r'wife',
  r'husband',
  r'son\b',
  r'daughter',
  r'baby',
  r'brother',
  r'sister',
  r'mak\b',
  r'emak',
  r'ibu\b',
  r'ayah',
  r'bapa\b',
  r'abah',
  r'nenek',
  r'atuk',
  r'opah',
  r'isteri',
  r'suami',
  r'anak\b',
  r'bayi',
  r'abang',
  r'kakak',
  r'adik',
  'أمي',
  'أبي',
  'جدتي',
  'جدي',
  'زوجتي',
  'زوجي',
  'ابني',
  'ابنتي',
  'طفلي',
];

const _numbers = {
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'satu': 1,
  'dua': 2,
  'tiga': 3,
  'empat': 4,
  'lima': 5,
  'enam': 6,
  'tujuh': 7,
  'lapan': 8,
  'sembilan': 9,
  'sepuluh': 10,
};

const _crowd = r'(people|persons?|pax|adults?|kids|children|orang|org|individu|nyawa|of us|family members|ahli keluarga|elderly|warga emas)';

final _cache = <String, RegExp>{};

RegExp _re(String p) => _cache.putIfAbsent(p, () {
  // A Latin pattern must start a word, so "kid" does not match "kidney".
  final latin = RegExp(r'^[a-z(\\]').hasMatch(p);
  return RegExp(latin ? '(?<![a-z0-9])(?:$p)' : p, unicode: true);
});

bool _has(String text, String p) => _re(p).hasMatch(text);

/// The same pattern rules for other readers: a Latin pattern must start a
/// word; an Arabic one may sit inside a word.
RegExp cuePattern(String p) => _re(p);

/// Lower case, plain quotes, single spaces.
String cleanText(String s) => _clean(s);

String _clean(String s) => s.toLowerCase().replaceAll(RegExp('[‘’`]'), "'").replaceAll(RegExp(r'\s+'), ' ').trim();

/// Ages in the text ("80 tahun", "aged 7", "my mother is 80"). They are never
/// people counts.
List<(int, int, int)> _ages(String s) {
  final out = <(int, int, int)>[];
  void add(RegExpMatch m, int group) {
    final n = int.tryParse(m.group(group)!);
    if (n != null && n <= 120) out.add((n, m.start, m.end));
  }

  for (final m in RegExp(r'(\d{1,3}) ?(years?|yrs?|yo|y/o|tahun|thn|سنة|عام|عاما)(?![a-z])', unicode: true).allMatches(s)) {
    add(m, 1);
  }
  for (final m in RegExp(r'(?<![a-z])(aged?|umur|berumur|usia|عمره|عمرها) ?(\d{1,3})', unicode: true).allMatches(s)) {
    add(m, 2);
  }
  final who =
      r'(mother|mom|mum|father|dad|grandma|grandpa|grandmother|grandfather|wife|husband|son|daughter|mak|emak|ibu|ayah|bapa|abah|nenek|atuk|anak|he|she|dia)';
  for (final m in RegExp(
    '(?<![a-z])$who( saya| aku| i)?( is| was| berumur| umur)? (\\d{1,3})(?! ?(cm|m|km|kg|%|people|orang|org|pax))',
    unicode: true,
  ).allMatches(s)) {
    add(m, 4);
  }
  return out;
}

/// The people who need help: numbers next to people words are added up
/// ("2 adults and 3 kids" is 5); with no number, family words are counted.
int? _people(String s, List<(int, int, int)> ages) {
  bool inAge(int i) => ages.any((a) => i >= a.$2 && i < a.$3);
  var sum = 0;
  var found = false;
  for (final m in RegExp('(?<!\\d)(\\d{1,2}) ?$_crowd', unicode: true).allMatches(s)) {
    if (inAge(m.start)) continue;
    sum += int.parse(m.group(1)!);
    found = true;
  }
  for (final m in RegExp('(?<![a-z])(${_numbers.keys.join('|')}) $_crowd', unicode: true).allMatches(s)) {
    sum += _numbers[m.group(1)]!;
    found = true;
  }
  final m = RegExp(r'(?<![a-z])(family of|keluarga|we are|we.re|kami) (\d{1,2})(?! ?(years?|tahun))').firstMatch(s);
  if (!found && m != null) {
    sum = int.parse(m.group(2)!);
    found = true;
  }
  if (!found && RegExp(r'(?<![a-z])(seorang|sorang)').hasMatch(s)) return 1;
  if (found) return sum.clamp(1, 99);
  var n = 0;
  for (final p in _persons) {
    n += _re(p).allMatches(s).length;
  }
  if (RegExp(r'(?<![a-z])parents').hasMatch(s)) n += 2;
  return n == 0 ? null : n.clamp(1, 99);
}

/// Reads a request with fixed word lists in English, Malay and Arabic. It
/// runs on the phone with no signal, and always runs before any AI.
class RuleParser implements NeedParser {
  const RuleParser();

  NeedDraft read(String text) {
    final s = _clean(text);
    if (s.isEmpty) return const NeedDraft();
    NeedCategory? best;
    var top = 0;
    // Map order is the tie-break: rescue beats medical beats search, and so on.
    for (final MapEntry(key: c, value: cues) in _cues.entries) {
      var score = 0;
      for (final (p, w) in cues) {
        if (_has(s, p)) score += w;
      }
      if (score > top) {
        top = score;
        best = c;
      }
    }
    final ages = _ages(s);
    final flags = <NeedFlag>{
      for (final MapEntry(key: f, value: cues) in _flagCues.entries)
        if (cues.any((p) => _has(s, p))) f,
      if (ages.any((a) => a.$1 >= 60)) NeedFlag.elderly,
      if (ages.any((a) => a.$1 <= 12)) NeedFlag.child,
    };
    return NeedDraft(category: best, people: _people(s, ages), flags: flags);
  }

  @override
  Future<NeedDraft> parse(String text) async => read(text);
}

// ------------------------------------------------------------ the steps

enum ReadState { done, skipped, failed }

/// One line of the visible step log: who read the text and what they found.
class AiStep {
  /// "On this phone" or "Gemini" (English; the screen translates it).
  final String who;
  final ReadState state;
  final NeedDraft? draft;

  /// Why it was skipped or failed (English; the screen translates it).
  final String? note;
  const AiStep(this.who, this.state, {this.draft, this.note});
}

class ReadResult {
  final NeedDraft draft;
  final List<AiStep> steps;

  /// True when Gemini's answer is the one used.
  final bool byAi;
  const ReadResult(this.draft, this.steps, {this.byAi = false});
}

/// Short reasons for the step log when an AI reader can't answer.
abstract interface class ShortError implements Exception {
  String get short;
}

/// Reads [text] with the rules first, then with [ai] when there is one.
/// Gemini's answer wins when it gives a kind of need; if it fails, the rules'
/// answer is kept. [noAi] says why there is no AI reader ("AI is off").
Future<ReadResult> readNeed(String text, {NeedParser rules = const RuleParser(), NeedParser? ai, String? noAi}) async {
  final r = await rules.parse(text);
  final steps = [r.isEmpty ? const AiStep('On this phone', ReadState.failed, note: 'Found nothing') : AiStep('On this phone', ReadState.done, draft: r)];
  if (ai == null) {
    return ReadResult(r, [...steps, AiStep('Gemini', ReadState.skipped, note: noAi ?? 'AI is off')]);
  }
  try {
    final g = await ai.parse(text);
    steps.add(AiStep('Gemini', ReadState.done, draft: g));
    final useRulesKind = (g.category == null || g.category == NeedCategory.other) && r.category != null;
    return ReadResult(NeedDraft(category: useRulesKind ? r.category : g.category, people: g.people ?? r.people, flags: g.flags), steps, byAi: true);
  } catch (e) {
    steps.add(AiStep('Gemini', ReadState.failed, note: e is ShortError ? e.short : 'No answer'));
    return ReadResult(r, steps);
  }
}
