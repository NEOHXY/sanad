import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'cards.dart';
import 'describe_sheet.dart';
import 'need_detail.dart';

/// "Post a need" as a bottom sheet, one step per screen. Built to take under
/// 30 seconds with big chips and no typing; the note is optional.
Future<void> showNeedSheet(BuildContext context, {NeedCategory? category}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => FractionallySizedBox(heightFactor: 0.92, child: NeedSheet(category: category)),
);

class NeedSheet extends StatefulWidget {
  final NeedCategory? category;
  const NeedSheet({super.key, this.category});

  @override
  State<NeedSheet> createState() => _NeedSheetState();
}

class _NeedSheetState extends State<NeedSheet> {
  static const _steps = 5;
  late int _step = widget.category == null ? 0 : 1;
  late NeedCategory? _category = widget.category;
  int _people = 1;
  final _flags = <NeedFlag>{};
  LatLng? _place;
  final _note = TextEditingController();
  late final _phone = TextEditingController(text: StoreScope.read(context).me?.phone ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _canNext => switch (_step) {
    0 => _category != null,
    3 => _place != null,
    _ => true,
  };

  Future<void> _next() async {
    if (_step < _steps - 1) {
      setState(() => _step++);
    } else {
      await _post();
    }
  }

  /// Fills the form from typed words, then walks the person through each
  /// filled step so they check it before posting.
  Future<void> _describe() async {
    final r = await showDescribeSheet(context);
    if (r == null || !mounted) return;
    final (words, d) = r;
    setState(() {
      if (d.category != null) _category = d.category;
      if (d.people != null) _people = d.people!;
      _flags
        ..clear()
        ..addAll(d.flags);
      _note.text = words.length > 200 ? words.substring(0, 200) : words;
      _step = _category == null ? 0 : 1;
    });
  }

  Future<void> _post() async {
    final store = StoreScope.read(context);
    final nav = Navigator.of(context);
    if (_category == null || _place == null) return;
    setState(() => _busy = true);
    final dupes = store.duplicatesOf(category: _category!, lat: _place!.latitude, lng: _place!.longitude);
    if (dupes.isNotEmpty) {
      final same = await _askSame(dupes.first);
      if (!mounted) return;
      if (same == null) {
        setState(() => _busy = false);
        return;
      }
      if (same) {
        nav.pop();
        nav.push(MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: dupes.first.id)));
        return;
      }
    }
    final n = await store.postNeed(
      category: _category!,
      people: _people,
      flags: _flags,
      lat: _place!.latitude,
      lng: _place!.longitude,
      note: _note.text,
      phone: _phone.text,
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    nav.pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: n.id)));
    messenger.showSnackBar(SnackBar(content: Text(t('Posted. Helpers nearby can see it.'))));
  }

  Future<bool?> _askSame(Need d) => askSameRequest(context, d, _place!);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final title = switch (_step) {
      0 => t('What do you need?'),
      1 => t('How many people?'),
      2 => t('Anyone at extra risk?'),
      3 => t('Where?'),
      _ => t('Anything else?'),
    };
    final body = switch (_step) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in NeedCategory.orderedFor(store.event?.type))
                BigChip(
                  icon: c.icon,
                  label: t(c.label),
                  selected: _category == c,
                  onTap: () => setState(() {
                    _category = c;
                    _step = 1;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(onPressed: _describe, icon: const Icon(Icons.auto_awesome_rounded), label: Text(t('Say it in words'))),
        ],
      ),
      1 => PeopleCounter(_people, onChanged: (n) => setState(() => _people = n)),
      2 => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final f in NeedFlag.values)
            BigChip(label: t(f.label), selected: _flags.contains(f), onTap: () => setState(() => _flags.contains(f) ? _flags.remove(f) : _flags.add(f))),
        ],
      ),
      3 => PlaceField(initial: _place, onChanged: (p) => setState(() => _place = p)),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _note,
            maxLength: 200,
            maxLines: 3,
            minLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: t('e.g. water at knee level, mother cannot walk')),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: t('Phone (optional)'), helperText: t('Only the helper who takes this sees it.'), helperMaxLines: 2),
          ),
        ],
      ),
    };
    final last = _step == _steps - 1;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (_step > 0)
                  IconButton(tooltip: t('Back'), onPressed: () => setState(() => _step--), icon: const BackButtonIcon())
                else
                  const SizedBox(width: 48),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _steps; i++)
                        AnimatedContainer(
                          duration: K.fast,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _step ? 20 : 7,
                          height: 7,
                          decoration: BoxDecoration(color: i <= _step ? K.accent : K.surfaceHigh, borderRadius: BorderRadius.circular(99)),
                        ),
                    ],
                  ),
                ),
                IconButton(tooltip: t('Close'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                Text(title, style: tt.headlineMedium),
                const SizedBox(height: 20),
                body,
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                style: last
                    ? FilledButton.styleFrom(backgroundColor: K.red, minimumSize: const Size(0, 58))
                    : FilledButton.styleFrom(minimumSize: const Size(0, 58)),
                onPressed: _canNext && !_busy ? _next : null,
                child: Text(last ? t('Post') : (_step == 2 && _flags.isEmpty ? t('No one, next') : t('Next'))),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A large chip for panic-proof taps (at least 56 px tall).
class BigChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const BigChip({super.key, this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? K.accentSoft : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: selected ? K.accent : K.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 20, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, color: selected ? K.accent : K.onSurfaceVariant), const SizedBox(width: 10)],
              Text(
                label,
                style: TextStyle(fontFamily: K.font, fontSize: 16, fontWeight: FontWeight.w700, color: selected ? K.accentInk : K.onSurface),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// "Same request?" before posting: true opens the one already there, false
/// posts mine, null goes back.
Future<bool?> askSameRequest(BuildContext context, Need d, LatLng place) {
  final store = StoreScope.read(context);
  return showModalBottomSheet<bool>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('Someone nearby already asked for this.'), style: Theme.of(c).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(t('Same request?'), style: Theme.of(c).textTheme.bodyLarge?.copyWith(color: K.onSurfaceVariant)),
            const SizedBox(height: 16),
            KCard(
              color: K.surfaceLow,
              child: Row(
                children: [
                  TintIcon(d.category.icon, color: needColor(d, store.now())),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(needTitle(d), style: Theme.of(c).textTheme.titleMedium),
                        if (d.note.isNotEmpty) Text(d.note, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        MetaLine([
                          distanceLabel(distanceKm(place.latitude, place.longitude, d.lat, d.lng)),
                          agoText(d.createdAt, store.now()),
                          t(d.status.label),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Yes, open it'))),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => Navigator.pop(c, false), child: Text(t('No, post mine'))),
          ],
        ),
      ),
    ),
  );
}

/// Fewer and More around a big count, from 1 to 99.
class PeopleCounter extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const PeopleCounter(this.value, {super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) => KCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
    child: Row(
      children: [
        RoundIconButton(icon: Icons.remove_rounded, label: t('Fewer'), size: 56, onTap: value > 1 ? () => onChanged(value - 1) : null),
        Expanded(
          child: Column(
            children: [
              BigNumber('$value', size: 48),
              Text(value == 1 ? t('person') : t('people'), style: metaStyle()),
            ],
          ),
        ),
        RoundIconButton(icon: Icons.add_rounded, label: t('More'), size: 56, onTap: value < 99 ? () => onChanged(value + 1) : null),
      ],
    ),
  );
}
