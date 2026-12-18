import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ai/call_reader.dart';
import '../../ai/need_reader.dart';
import '../../domain/models.dart';
import '../../domain/triage.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'describe_sheet.dart' show draftText;
import 'location_picker.dart';
import 'need_detail.dart';
import 'need_form.dart';

/// "Take a call": a volunteer on the phone with someone who needs help.
/// Four steps: rule out a true emergency, find the need, ask the right
/// questions, then call 999 or post it to the Help board.
class CallPage extends StatefulWidget {
  const CallPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CallPage()));

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  static const _labels = ['Safety', 'Need', 'Questions', 'Plan'];

  int _step = 0;
  int _reached = 0;
  final _notes = TextEditingController();
  CallRead? _read;
  String? _readFor;
  bool _busy = false;

  /// Signs the volunteer ticked (or the reader ticked for them).
  final _ticked = <DangerSign>{};

  /// Signs the reader found, marked "From the notes".
  Set<DangerSign> _found = const {};
  NeedCategory? _category;
  int _people = 1;
  final _flags = <NeedFlag>{};

  /// Answers for each kind of need, so switching kind loses nothing.
  final _answersBy = <NeedCategory, Map<String, Object>>{};
  final _fields = <String, TextEditingController>{};
  final _summary = TextEditingController();
  bool _summaryTouched = false;
  final _phone = TextEditingController();
  LatLng? _place;

  @override
  void initState() {
    super.initState();
    _notes.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _notes.dispose();
    _summary.dispose();
    _phone.dispose();
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, Object> get _answers => _category == null ? {} : _answersBy.putIfAbsent(_category!, () => {});
  Set<DangerSign> get _signs => {..._ticked, ...signsFromAnswers(_category, _answers)};
  Set<NeedFlag> get _allFlags => {..._flags, ...flagsFromAnswers(_category, _answers)};
  bool get _fresh => _read != null && _readFor == _notes.text.trim();

  Future<void> _readNotes() async {
    final words = _notes.text.trim();
    if (words.isEmpty) return;
    _hideKeyboard();
    setState(() => _busy = true);
    final r = await StoreScope.read(context).readCallText(words);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _read = r;
      _readFor = words;
      _found = r.draft.signs;
      _ticked.addAll(r.draft.signs);
      final d = r.draft.need;
      if (d.category != null) _category = d.category;
      if (d.people != null) _people = d.people!;
      _flags.addAll(d.flags);
    });
  }

  /// Drops focus for good, so the keyboard does not come back when a sheet
  /// closes.
  void _hideKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  void _setSign(DangerSign s, bool on) => setState(() {
    if (on) {
      _ticked.add(s);
    } else {
      _ticked.remove(s);
      // An answer that pointed to this sign is cleared too.
      for (final q in questionsFor[_category] ?? const <Question>[]) {
        if (q.sign == s) _answers.remove(q.id);
      }
    }
  });

  void _go(int step) => setState(() {
    _hideKeyboard();
    if (step == 2) _answers.addAll(answersFromSigns(_category, _ticked, _answers));
    if (step == 3 && !_summaryTouched) _summary.text = _makeSummary();
    _step = step;
    if (step > _reached) _reached = step;
  });

  String _makeSummary() {
    final notes = _notes.text.trim();
    return callSummary(category: _category, answers: _answers, lead: _read?.draft.line ?? (notes.isEmpty ? null : notes), tr: t);
  }

  TextEditingController _field(Question q) {
    final answers = _answers;
    return _fields.putIfAbsent('${_category!.name}.${q.id}', () {
      final c = TextEditingController(text: answers[q.id] is String ? answers[q.id]! as String : '');
      c.addListener(() {
        final v = c.text.trim();
        if (v.isEmpty) {
          answers.remove(q.id);
        } else {
          answers[q.id] = v;
        }
      });
      return c;
    });
  }

  Future<void> _call999() => launchUrl(Uri(scheme: 'tel', path: '999'));

  Future<void> _pickPlace() async {
    final store = StoreScope.read(context);
    final p = await LocationPicker.pick(context, _place ?? LatLng(store.originLat, store.originLng));
    if (p != null && mounted) setState(() => _place = p);
  }

  /// Opens the SMS app with the note, their place and phone, to pass the
  /// request to a rescuer or coordinator. The volunteer picks who and sends.
  Future<void> _sms() async {
    final p = _place;
    final signs = _signs;
    final body = [
      if (signs.isNotEmpty) t('Danger: {signs}', {'signs': listText(DangerSign.values.where(signs.contains).map((s) => t(s.label)))}),
      _summary.text.trim(),
      if (p != null) 'https://www.openstreetmap.org/?mlat=${p.latitude.toStringAsFixed(5)}&mlon=${p.longitude.toStringAsFixed(5)}#map=17',
      if (_phone.text.trim().isNotEmpty) t('Caller: {phone}', {'phone': _phone.text.trim()}),
    ].where((s) => s.isNotEmpty).join('\n');
    await launchUrl(Uri(scheme: 'sms', queryParameters: {'body': body}));
  }

  Future<void> _post() async {
    final store = StoreScope.read(context);
    final nav = Navigator.of(context);
    final c = _category;
    final p = _place;
    if (c == null) return;
    if (p == null) {
      toast(context, t('Pin their place first.'));
      return;
    }
    setState(() => _busy = true);
    final dupes = store.duplicatesOf(category: c, lat: p.latitude, lng: p.longitude);
    if (dupes.isNotEmpty) {
      final same = await askSameRequest(context, dupes.first, p);
      if (!mounted) return;
      if (same == null) {
        setState(() => _busy = false);
        return;
      }
      if (same) {
        nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: dupes.first.id)));
        return;
      }
    }
    final n = await store.postNeed(
      category: c,
      people: _people,
      flags: _allFlags,
      lat: p.latitude,
      lng: p.longitude,
      note: _summary.text,
      phone: _phone.text,
      signs: _signs,
    );
    if (!mounted) return;
    final m = ScaffoldMessenger.of(context);
    nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: n.id)));
    m.showSnackBar(SnackBar(content: Text(t('Posted. Helpers nearby can see it.'))));
  }

  Future<void> _openGroup(SignGroup g) {
    _hideKeyboard();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, redraw) {
          final on = _signs;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      TintIcon(g.icon, color: K.red, size: 40),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t(g.label), style: Theme.of(c).textTheme.headlineSmall)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final s in DangerSign.values.where((s) => s.group == g))
                    CheckboxListTile(
                      value: on.contains(s),
                      onChanged: (v) {
                        _setSign(s, v ?? false);
                        redraw(() {});
                      },
                      title: Text(t(s.label)),
                      subtitle: _found.contains(s) ? Text(t('From the notes'), style: metaStyle(color: K.red)) : null,
                      activeColor: K.red,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => Navigator.pop(c), child: Text(t('Done'))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signs = _signs;
    final body = switch (_step) {
      0 => _safety(context, signs),
      1 => _need(context),
      2 => _questions(context),
      _ => _plan(context, signs),
    };
    final canNext = switch (_step) {
      0 => true,
      1 => _category != null,
      2 => true,
      _ => !_busy,
    };
    final last = _step == 3;
    final nextLabel = switch (_step) {
      0 => signs.isEmpty ? t('No danger sign') : t('Continue'),
      3 => signs.isEmpty ? t('Post to Help board') : t('Post'),
      _ => t('Next'),
    };
    void next() => last ? _post() : _go(_step + 1);
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Take a call')),
        leading: _step == 0
            ? IconButton(tooltip: t('Close'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded))
            : IconButton(tooltip: t('Back'), onPressed: () => _go(_step - 1), icon: const BackButtonIcon()),
      ),
      body: Column(
        children: [
          _Steps(labels: [for (final l in _labels) t(l)], step: _step, reached: _reached, onTap: _go),
          Expanded(
            // A new list for each step, so each one starts at the top.
            child: PageBody(key: ValueKey(_step), padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: body),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: signs.isEmpty
              ? FilledButton(onPressed: canNext ? next : null, child: Text(nextLabel))
              : Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: K.red),
                        onPressed: _call999,
                        child: ButtonLabel(Icons.call_rounded, t('Call 999'), color: K.red),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 58)),
                        onPressed: canNext ? next : null,
                        child: Text(nextLabel),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ 1 safety

  List<Widget> _safety(BuildContext context, Set<DangerSign> signs) {
    final tt = Theme.of(context).textTheme;
    final r = _read;
    final empty = _notes.text.trim().isEmpty;
    return [
      Headline(t('First, rule out an emergency.')),
      KCard(
        color: K.surfaceLow,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('What does the caller say?'), style: tt.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _notes,
              minLines: 3,
              maxLines: 6,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: t('Type as you listen. e.g. father fell, not waking, water rising'),
                hintMaxLines: 3,
                fillColor: Colors.white,
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), backgroundColor: Colors.white),
                onPressed: _busy || empty || _fresh ? null : _readNotes,
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(_busy ? t('Reading…') : t('Read it')),
              ),
            ),
            if (r != null)
              AnimatedOpacity(
                duration: K.fast,
                opacity: _fresh ? 1 : 0.45,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(children: [for (final s in r.steps) _StepLine(s)]),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 10),
        child: Text(t('Is any sign below reported?'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      ),
      KGroup(
        children: [for (final g in SignGroup.values) _GroupRow(group: g, count: signs.where((s) => s.group == g).length, onTap: () => _openGroup(g))],
      ),
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 10, 4, 0),
        child: Text(t('Sanad is not a medical tool. If unsure, call 999.'), style: tt.bodySmall),
      ),
      if (signs.isNotEmpty) ...[const SizedBox(height: 20), _Call999Card(signs)],
    ];
  }

  // ------------------------------------------------------------ 2 need

  List<Widget> _need(BuildContext context) {
    final store = StoreScope.of(context);
    return [
      Headline(t('What do they need?')),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final c in NeedCategory.orderedFor(store.event?.type))
            BigChip(icon: c.icon, label: t(c.label), selected: _category == c, onTap: () => setState(() => _category = c)),
        ],
      ),
      FieldLabel(t('How many people?')),
      PeopleCounter(_people, onChanged: (n) => setState(() => _people = n)),
      FieldLabel(t('Anyone at extra risk?')),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final f in NeedFlag.values)
            BigChip(label: t(f.label), selected: _flags.contains(f), onTap: () => setState(() => _flags.contains(f) ? _flags.remove(f) : _flags.add(f))),
        ],
      ),
    ];
  }

  // ------------------------------------------------------------ 3 questions

  List<Widget> _questions(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final answers = _answers;
    final qs = questionsFor[_category] ?? const <Question>[];
    return [
      Headline(t('Ask these')),
      for (final (i, q) in qs.indexed) ...[
        if (i > 0) const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 2, bottom: 10),
          child: Text(t(q.text), style: tt.titleMedium),
        ),
        if (q.yesNo)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (a, label) in const [(Answer.yes, 'Yes'), (Answer.no, 'No'), (Answer.unsure, 'Not sure')])
                BigChip(
                  label: t(label),
                  selected: answers[q.id] == a,
                  onTap: () => setState(() {
                    if (answers[q.id] == a) {
                      answers.remove(q.id);
                    } else {
                      answers[q.id] = a;
                    }
                  }),
                ),
            ],
          )
        else
          TextField(
            controller: _field(q),
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(counterText: ''),
          ),
        if (q.sign != null && answers[q.id] == q.redIf)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, start: 2),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, size: 16, color: K.red),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(t('Danger sign. Call 999.'), style: metaStyle(color: K.red)),
                ),
              ],
            ),
          ),
      ],
    ];
  }

  // ------------------------------------------------------------ 4 plan

  List<Widget> _plan(BuildContext context, Set<DangerSign> signs) {
    final tt = Theme.of(context).textTheme;
    final c = _category!;
    final flags = _allFlags;
    final u = callUrgency(c, _people, flags);
    final tip = tipFor[c];
    return [
      const SizedBox(height: 8),
      if (signs.isNotEmpty)
        _Call999Card(signs, also: true)
      else
        KCard(
          color: K.surfaceLow,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              TintIcon(c.icon, color: urgencyColor(u), size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('Post it to the Help board'), style: tt.titleMedium),
                    const SizedBox(height: 2),
                    Text(t('A helper nearby can take it.'), style: tt.bodySmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusChip(label: t(urgencyLabel(u)), icon: urgencyIcon(u), color: urgencyColor(u)),
                        MetaLine([draftText(NeedDraft(category: c, people: _people, flags: flags))]),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      SectionTitle(t('Tell the caller')),
      KGroup(
        children: [
          for (final line in [if (tip != null) t(tip), t('Keep your phone on.'), t('If it gets worse, call 999.')])
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
              child: Row(
                children: [
                  const Icon(Icons.record_voice_over_rounded, size: 20, color: K.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(line, style: tt.bodyLarge)),
                ],
              ),
            ),
        ],
      ),
      FieldLabel(t('Note for helpers')),
      TextField(
        controller: _summary,
        maxLength: 200,
        minLines: 3,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => _summaryTouched = true,
      ),
      FieldLabel(t('Where are they?')),
      KCard(
        onTap: _pickPlace,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
        child: Row(
          children: [
            TintIcon(Icons.location_on_rounded, color: _place == null ? K.amber : K.accent, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text(_place == null ? t('Pin their place') : t('Pinned on map'), style: tt.bodyLarge)),
            Text(_place == null ? t('Pick') : t('Change'), style: tt.labelLarge?.copyWith(color: K.accentInk)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _phone,
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(labelText: t('Their phone (optional)'), helperText: t('Only the helper who takes this sees it.'), helperMaxLines: 2),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(onPressed: _sms, icon: const Icon(Icons.sms_rounded), label: Text(t('Send by SMS'))),
    ];
  }
}

/// The four steps across the top. Steps already reached can be tapped.
class _Steps extends StatelessWidget {
  final List<String> labels;
  final int step;
  final int reached;
  final ValueChanged<int> onTap;
  const _Steps({required this.labels, required this.step, required this.reached, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Row(
      children: [
        for (final (i, label) in labels.indexed)
          Expanded(
            child: Semantics(
              button: i <= reached,
              selected: i == step,
              child: InkWell(
                borderRadius: K.r12,
                onTap: i <= reached && i != step ? () => onTap(i) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: K.fast,
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == step
                              ? K.accent
                              : i < step
                              ? K.accentSoft
                              : K.surfaceMid,
                        ),
                        child: i < step
                            ? const Icon(Icons.check_rounded, size: 16, color: K.accentInk)
                            : Text('${i + 1}', style: metaStyle(color: i == step ? Colors.white : K.outline, size: 13)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: metaStyle(color: i == step ? K.onSurface : K.outline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _GroupRow extends StatelessWidget {
  final SignGroup group;
  final int count;
  final VoidCallback onTap;
  const _GroupRow({required this.group, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
        child: Row(
          children: [
            TintIcon(group.icon, color: count > 0 ? K.red : K.onSurfaceVariant, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t(group.label), style: tt.titleMedium),
                  Text(t(group.hint), style: tt.bodySmall),
                ],
              ),
            ),
            if (count > 0) Pill('$count', color: K.red, filled: true) else const Icon(Icons.chevron_right_rounded, color: K.outline),
          ],
        ),
      ),
    );
  }
}

/// Solid red: the signs found, and what to tell 999.
class _Call999Card extends StatelessWidget {
  final Set<DangerSign> signs;

  /// On the plan step: also post it, so helpers nearby know.
  final bool also;
  const _Call999Card(this.signs, {this.also = false});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    const white = TextStyle(color: Colors.white);
    return KCard(
      color: K.red,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emergency_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 10),
              Expanded(child: Text(t('Call 999 now'), style: tt.headlineSmall?.merge(white))),
            ],
          ),
          const SizedBox(height: 6),
          for (final s in DangerSign.values.where(signs.contains))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(Icons.warning_amber_rounded, size: 16, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t(s.label), style: tt.bodyMedium?.merge(white))),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(t('Tell 999 where they are and what is happening.'), style: tt.bodyMedium?.merge(white.copyWith(fontWeight: FontWeight.w700))),
          if (also) ...[const SizedBox(height: 4), Text(t('Then post it, so helpers nearby know.'), style: tt.bodyMedium?.merge(white))],
        ],
      ),
    );
  }
}

/// "On this phone  2 danger signs · Rescue · 1 person".
class _StepLine extends StatelessWidget {
  final CallStep s;
  const _StepLine(this.s);

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (s.state) {
      ReadState.done => (Icons.check_circle_rounded, K.green),
      ReadState.skipped => (Icons.remove_circle_outline_rounded, K.outline),
      ReadState.failed => (Icons.error_outline_rounded, K.amber),
    };
    final d = s.draft;
    final what = d == null
        ? t(s.note ?? '')
        : [
            if (d.signs.isNotEmpty) d.signs.length == 1 ? t('1 danger sign') : t('{n} danger signs', {'n': d.signs.length}),
            if (!d.need.isEmpty) draftText(d.need),
          ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: t(s.who),
                    style: metaStyle(color: K.onSurfaceVariant),
                  ),
                  TextSpan(text: '  $what', style: metaStyle()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
