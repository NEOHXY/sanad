import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/bulletins.dart';
import '../domain/models.dart';
import '../domain/triage.dart';
import '../l10n/strings.dart';
import 'call_reader.dart';
import 'need_reader.dart';

/// Google's newest Flash model, by its moving name. A build can pick another
/// with `--dart-define=GEMINI_MODEL=...`. TODO verify the name still works
/// before the demo.
const geminiModel = String.fromEnvironment('GEMINI_MODEL', defaultValue: 'gemini-flash-latest');

/// The lighter model, tried once when the main one is busy or out of quota.
const geminiBackupModel = 'gemini-flash-lite-latest';

/// The key baked in at build time (`--dart-define-from-file=secrets.json`).
/// Empty in the repo and in builds without it.
const geminiBuildKey = String.fromEnvironment('GEMINI_API_KEY');

typedef HttpPost = Future<(int, String)> Function(Uri url, Map<String, String> headers, String body, Duration timeout);

Future<(int, String)> _ioPost(Uri url, Map<String, String> headers, String body, Duration timeout) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final req = await client.postUrl(url).timeout(timeout);
    headers.forEach(req.headers.set);
    req.add(utf8.encode(body));
    final res = await req.close().timeout(timeout);
    return (res.statusCode, await res.transform(utf8.decoder).join().timeout(timeout));
  } finally {
    client.close(force: true);
  }
}

/// The network call; tests swap it for a fake.
HttpPost geminiPost = _ioPost;

class GeminiError implements ShortError {
  @override
  final String short;
  final int? status;
  const GeminiError(this.short, {this.status});

  @override
  String toString() => 'GeminiError($status): $short';
}

/// Plain English reasons for the step log. The screen translates them.
String _why(int code, String body) {
  final b = body.toLowerCase();
  if (code == 400 && b.contains('api key')) return 'Key not valid';
  if (code == 401 || code == 403) return 'Key not allowed';
  if (code == 404) return 'Model not found';
  if (code == 429) return 'Out of quota, try later';
  if (code >= 500) return 'Gemini is busy, try again';
  return 'Gemini error $code';
}

/// A small Gemini client: one call that returns JSON in a fixed shape.
class Gemini {
  final String apiKey;
  final String model;
  const Gemini(this.apiKey, {this.model = geminiModel});

  Future<(int, String)> _send(String m, String body, Duration timeout) async {
    try {
      return await geminiPost(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent'),
        {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
        body,
        timeout,
      );
    } on TimeoutException {
      throw const GeminiError('No answer, try again');
    } on SocketException {
      throw const GeminiError('No signal');
    } on HttpException {
      throw const GeminiError('No signal');
    }
  }

  /// Asks Gemini and returns its JSON answer, which follows [schema].
  Future<Map<String, Object?>> ask({
    required String system,
    required String user,
    required Map<String, Object?> schema,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final body = jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': system},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': user},
          ],
        },
      ],
      'generationConfig': {'temperature': 0, 'responseMimeType': 'application/json', 'responseSchema': schema},
    });
    var (code, text) = await _send(model, body, timeout);
    if ((code == 429 || code >= 500) && model != geminiBackupModel) {
      (code, text) = await _send(geminiBackupModel, body, timeout);
    }
    if (code != 200) throw GeminiError(_why(code, text), status: code);
    try {
      final j = jsonDecode(text) as Map;
      final parts = ((j['candidates'] as List).first as Map)['content']['parts'] as List;
      final out = parts.map((p) => (p as Map)['text'] ?? '').join();
      return (jsonDecode(out) as Map).cast<String, Object?>();
    } catch (_) {
      throw const GeminiError('Unclear answer');
    }
  }
}

// ------------------------------------------------------------ reading a need

const _needSystem = '''
You read one short request for help sent from a crisis area in Malaysia. It may be in English, Malay or Arabic, with slang, short forms or typos. Fill the fields from the text only. Do not guess.
$_needFields''';

const _needFields = '''
category: the main kind of help needed.
- rescue: someone must be moved out of danger now (trapped, rising water, collapse, fire).
- medical: injury, illness or medicine.
- search: a missing person.
- water: drinking water.
- food: food or baby milk.
- shelter: a place to stay, tents, blankets.
- power: electricity, a generator, charging.
- transport: a ride somewhere.
- care: someone who needs looking after.
- cleanup: mud, debris, fallen trees.
- other: none of these.
people: how many people need the help. Do not count the writer unless they say "we" or "kami". Use 1 when unclear. Ages are not counts.
flags: who is at extra risk. elderly: 60 or older. disabled: cannot walk, wheelchair, bedridden, blind. pregnant. child: 12 or younger, babies. medical: a condition such as diabetes, dialysis, asthma, a heart problem.''';

final _needSchema = <String, Object?>{
  'type': 'OBJECT',
  'properties': {
    'category': {
      'type': 'STRING',
      'enum': [for (final c in NeedCategory.values) c.name],
    },
    'people': {'type': 'INTEGER'},
    'flags': {
      'type': 'ARRAY',
      'items': {
        'type': 'STRING',
        'enum': [for (final f in NeedFlag.values) f.name],
      },
    },
  },
  'required': ['category', 'people', 'flags'],
};

/// Turns Gemini's answer into a draft, dropping anything it made up.
NeedDraft draftFromJson(Map<String, Object?> j) {
  NeedCategory? category;
  for (final c in NeedCategory.values) {
    if (c.name == j['category']) category = c;
  }
  final n = (j['people'] as num?)?.toInt();
  final names = (j['flags'] as List?)?.whereType<String>().toSet() ?? const <String>{};
  return NeedDraft(
    category: category,
    people: n == null || n < 1 ? null : n.clamp(1, 99),
    flags: {
      for (final f in NeedFlag.values)
        if (names.contains(f.name)) f,
    },
  );
}

class GeminiParser implements NeedParser {
  final Gemini gemini;
  const GeminiParser(this.gemini);

  @override
  Future<NeedDraft> parse(String text) async => draftFromJson(await gemini.ask(system: _needSystem, user: text.trim(), schema: _needSchema));
}

// ------------------------------------------------------------ reading a call

const _callSystem =
    '''
You help a volunteer who is taking a phone call in a crisis in Malaysia. You read the volunteer's quick notes of what the caller says. They may be in English, Malay or Arabic, with slang, short forms or typos. Fill the fields from the notes only. Do not guess. Give no advice.
signs: the danger signs the notes report, from this list only. Leave a sign out when the notes deny it ("no smoke") or do not mention it.
- notBreathing: not breathing, or fighting for breath.
- choking.
- chestPain: chest pain, pressure or tightness.
- blueLips: lips or face turning blue or grey.
- cantWake: unconscious, cannot be woken.
- seizure: having a fit.
- confused: suddenly confused.
- stroke: face drooping, an arm weak, or slurred speech.
- bleeding: heavy bleeding.
- injury: a serious injury after a fall, crash or collapse.
- waterRising: trapped, or flood water rising around them.
- sweptAway: in fast water, or swept away.
- fire: fire or thick smoke.
- collapse: a building falling, or someone buried.
- liveWire: a live or fallen wire, or an electric shock.
- swelling: lips, tongue or throat swelling fast.
- birth: in labour, waters broke, or the baby is coming.
- selfHarm: a suicide attempt or self-harm.
$_needFields
summary: one short line, at most 120 characters, in the language of the notes: who needs what, and where. No advice.''';

final _callSchema = <String, Object?>{
  'type': 'OBJECT',
  'properties': {
    'signs': {
      'type': 'ARRAY',
      'items': {
        'type': 'STRING',
        'enum': [for (final s in DangerSign.values) s.name],
      },
    },
    ...(_needSchema['properties']! as Map<String, Object?>),
    'summary': {'type': 'STRING'},
  },
  'required': ['signs', 'category', 'people', 'flags', 'summary'],
};

/// Turns Gemini's answer about a call into a draft, dropping anything it
/// made up.
CallDraft callDraftFromJson(Map<String, Object?> j) {
  final names = (j['signs'] as List?)?.whereType<String>().toSet() ?? const <String>{};
  final line = (j['summary'] as String?)?.trim() ?? '';
  return CallDraft(
    signs: {
      for (final s in DangerSign.values)
        if (names.contains(s.name)) s,
    },
    need: draftFromJson(j),
    line: line.isEmpty ? null : (line.length > 160 ? line.substring(0, 160) : line),
  );
}

class GeminiCallParser implements CallParser {
  final Gemini gemini;
  const GeminiCallParser(this.gemini);

  @override
  Future<CallDraft> parse(String text) async => callDraftFromJson(await gemini.ask(system: _callSystem, user: text.trim(), schema: _callSchema));
}

// ------------------------------------------------------------ summing up

const _sumSchema = <String, Object?>{
  'type': 'OBJECT',
  'properties': {
    'lines': {
      'type': 'ARRAY',
      'items': {'type': 'STRING'},
    },
  },
  'required': ['lines'],
};

String _ago(DateTime at, DateTime now) {
  final m = now.difference(at).inMinutes;
  if (m < 60) return '$m min ago';
  if (m < 48 * 60) return '${m ~/ 60} h ago';
  return '${m ~/ (24 * 60)} d ago';
}

/// The text sent to Gemini: verified updates only, newest first.
String sumPrompt(List<Bulletin> verified, DateTime now) => [
  for (final (i, b) in verified.indexed)
    '${i + 1}. [${b.category.name}] ${b.title}${b.area.isEmpty ? '' : ' (${b.area})'}, ${_ago(b.createdAt, now)}: ${b.body.replaceAll('\n', ' ')}',
].join('\n');

/// Sums up [verified] updates in at most three short lines, in [lang].
Future<List<String>> sumUp(Gemini g, List<Bulletin> verified, Lang lang, DateTime now) async {
  final language = switch (lang) {
    Lang.en => 'English',
    Lang.ms => 'Malay',
    Lang.ar => 'Arabic',
  };
  final j = await g.ask(
    system:
        'You sum up verified crisis updates for people in the area. Write at most 3 short lines in $language, most urgent first, in plain words. '
        'Name the places. Use only facts in the updates; add no advice, numbers or places they do not give.',
    user: sumPrompt(verified, now),
    schema: _sumSchema,
  );
  return [
    for (final l in (j['lines'] as List? ?? const []).whereType<String>())
      if (l.trim().isNotEmpty) l.trim().length > 200 ? '${l.trim().substring(0, 199)}…' : l.trim(),
  ].take(3).toList();
}
