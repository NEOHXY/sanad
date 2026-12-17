import 'package:flutter/material.dart';

import '../../ai/need_reader.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// "Say it in words": the person types the request, the phone reads it (and
/// Gemini, when it is on), and the form is filled in for them to check.
/// Returns the words and what was found, or null.
Future<(String, NeedDraft)?> showDescribeSheet(BuildContext context) =>
    showModalBottomSheet<(String, NeedDraft)>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _DescribeSheet());

class _DescribeSheet extends StatefulWidget {
  const _DescribeSheet();

  @override
  State<_DescribeSheet> createState() => _DescribeSheetState();
}

class _DescribeSheetState extends State<_DescribeSheet> {
  final _text = TextEditingController();
  ReadResult? _res;
  String? _readFor;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _fresh => _res != null && _readFor == _text.text.trim();

  Future<void> _read() async {
    final words = _text.text.trim();
    if (words.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final r = await StoreScope.read(context).readNeedText(words);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _res = r;
      _readFor = words;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final r = _res;
    final canUse = _fresh && !r!.draft.isEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t('Say it in words'), style: tt.headlineSmall),
              const SizedBox(height: 14),
              TextField(
                controller: _text,
                autofocus: true,
                maxLength: 200,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: t("e.g. my mother is 80, can't walk, water at knee level")),
              ),
              if (r != null) ...[const SizedBox(height: 4), _Result(r, stale: !_fresh)],
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 58)),
                onPressed: _busy || _text.text.trim().isEmpty
                    ? null
                    : canUse
                    ? () => Navigator.pop(context, (_readFor!, r.draft))
                    : _read,
                child: _busy
                    ? Text(t('Reading…'))
                    : canUse
                    ? ButtonLabel(Icons.check_rounded, t('Use this'))
                    : ButtonLabel(Icons.auto_awesome_rounded, t('Read it')),
              ),
              if (canUse) ...[const SizedBox(height: 8), Text(t('Check each step before you post.'), textAlign: TextAlign.center, style: tt.bodySmall)],
            ],
          ),
        ),
      ),
    );
  }
}

/// "a · b · c" for a draft: "Rescue · 1 person · Elderly".
String draftText(NeedDraft d) => [
  if (d.category != null) t(d.category!.label),
  if (d.people != null) d.people == 1 ? t('1 person') : t('{n} people', {'n': d.people}),
  for (final f in NeedFlag.values)
    if (d.flags.contains(f)) t(f.label),
].join(' · ');

/// What was found, then the step log: who read it and what they said.
class _Result extends StatelessWidget {
  final ReadResult r;
  final bool stale;
  const _Result(this.r, {required this.stale});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final d = r.draft;
    final found = d.category != null;
    return AnimatedOpacity(
      duration: K.fast,
      opacity: stale ? 0.45 : 1,
      child: KCard(
        color: K.surfaceLow,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TintIcon(found ? d.category!.icon : Icons.help_outline_rounded, color: found ? K.accent : K.amber, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(found ? t(d.category!.label) : t('Not sure what you need'), style: tt.titleMedium),
                      if (found)
                        MetaLine([draftText(NeedDraft(people: d.people, flags: d.flags))])
                      else
                        Text(t('Add a few words, or pick it in the form.'), style: tt.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: K.surfaceHigh),
            const SizedBox(height: 8),
            for (final s in r.steps) _StepLine(s),
          ],
        ),
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  final AiStep s;
  const _StepLine(this.s);

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (s.state) {
      ReadState.done => (Icons.check_circle_rounded, K.green),
      ReadState.skipped => (Icons.remove_circle_outline_rounded, K.outline),
      ReadState.failed => (Icons.error_outline_rounded, K.amber),
    };
    final what = s.draft != null ? draftText(s.draft!) : t(s.note ?? '');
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
