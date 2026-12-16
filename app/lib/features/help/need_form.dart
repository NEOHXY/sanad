import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'cards.dart';
import 'need_detail.dart';

/// Ask for help. Built to take under 30 seconds: pick a kind, set the count,
/// post. Everything else is optional.
class NeedForm extends StatefulWidget {
  const NeedForm({super.key});

  @override
  State<NeedForm> createState() => _NeedFormState();
}

class _NeedFormState extends State<NeedForm> {
  NeedCategory? _category;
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

  Future<void> _post() async {
    final store = StoreScope.read(context);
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
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => NeedDetail(needId: dupes.first.id)));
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
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => NeedDetail(needId: n.id)));
    toast(context, 'Posted. Volunteers nearby can see it.');
  }

  /// true: same request (open it). false: post mine. null: go back.
  Future<bool?> _askSame(Need d) {
    final store = StoreScope.read(context);
    return showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Is this the same request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${d.category.label} · ${peopleLabel(d.people)}', style: Theme.of(c).textTheme.titleMedium),
            if (d.note.isNotEmpty) Text(d.note),
            const SizedBox(height: 4),
            Text(
              '${distanceLabel(distanceKm(_place!.latitude, _place!.longitude, d.lat, d.lng))} from here · ${ago(d.createdAt, store.now())} · ${d.status.label}',
              style: Theme.of(c).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No, post mine')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Yes, open it')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ask for help')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        children: [
          const FieldLabel('What do you need?'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in NeedCategory.orderedFor(StoreScope.of(context).event?.type))
                ChoiceChip(
                  avatar: Icon(c.icon, size: 18, color: _category == c ? K.navy : K.onSurfaceVariant),
                  label: Text(c.label),
                  selected: _category == c,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          const FieldLabel('How many people?'),
          KCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(onPressed: _people > 1 ? () => setState(() => _people--) : null, icon: const Icon(Icons.remove)),
                Expanded(
                  child: Text('$_people', textAlign: TextAlign.center, style: t.titleLarge),
                ),
                IconButton(onPressed: _people < 50 ? () => setState(() => _people++) : null, icon: const Icon(Icons.add)),
              ],
            ),
          ),
          const FieldLabel('Anyone at extra risk?'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in NeedFlag.values)
                FilterChip(label: Text(f.label), selected: _flags.contains(f), onSelected: (on) => setState(() => on ? _flags.add(f) : _flags.remove(f))),
            ],
          ),
          const FieldLabel('Where?'),
          PlaceField(onChanged: (p) => setState(() => _place = p)),
          const FieldLabel('Note'),
          TextField(
            controller: _note,
            maxLines: 3,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'e.g. water at knee level, mother cannot walk'),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone (optional)', helperText: 'Only the volunteer who takes this sees it.'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: K.surface,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _category == null || _place == null || _busy ? null : _post,
              child: Text(_category == null ? 'Pick what you need' : 'Post'),
            ),
          ),
        ),
      ),
    );
  }
}
