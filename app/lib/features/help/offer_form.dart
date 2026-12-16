import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'cards.dart';

/// Offer to help: what you can do, how far you can go, for how long.
class OfferForm extends StatefulWidget {
  const OfferForm({super.key});

  @override
  State<OfferForm> createState() => _OfferFormState();
}

class _OfferFormState extends State<OfferForm> {
  final _caps = <Capability>{};
  double _radius = 5;
  Duration _for = const Duration(hours: 6);
  LatLng? _place;
  final _note = TextEditingController();
  late final _phone = TextEditingController(text: StoreScope.read(context).me?.phone ?? '');
  bool _busy = false;

  static const _spans = [Duration(hours: 2), Duration(hours: 6), Duration(hours: 12), Duration(hours: 24)];

  @override
  void dispose() {
    _note.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_caps.isEmpty || _place == null) return;
    setState(() => _busy = true);
    final store = StoreScope.read(context);
    await store.postOffer(
      capabilities: _caps,
      radiusKm: _radius,
      availableFor: _for,
      lat: _place!.latitude,
      lng: _place!.longitude,
      note: _note.text,
      phone: _phone.text,
    );
    if (!mounted) return;
    final n = store.matchesForMe.length;
    Navigator.pop(context);
    toast(context, n == 0 ? t('Thank you. No matching needs right now.') : t('Thank you. {n} needs fit what you can do.', {'n': n}));
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(t('Offer help'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        children: [
          FieldLabel(t('What can you do?')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in Capability.values)
                FilterChip(
                  avatar: Icon(c.icon, size: 18, color: _caps.contains(c) ? K.accent : K.onSurfaceVariant),
                  label: Text(t(c.label)),
                  selected: _caps.contains(c),
                  showCheckmark: false,
                  onSelected: (on) => setState(() => on ? _caps.add(c) : _caps.remove(c)),
                ),
            ],
          ),
          FieldLabel(t('How far can you go? {n} km', {'n': _radius.round()})),
          Slider(value: _radius, min: 1, max: 20, divisions: 19, label: '${_radius.round()} km', onChanged: (v) => setState(() => _radius = v)),
          FieldLabel(t('For how long?')),
          Wrap(
            spacing: 8,
            children: [for (final d in _spans) ChoiceChip(label: Text('${d.inHours} h'), selected: _for == d, onSelected: (_) => setState(() => _for = d))],
          ),
          FieldLabel(t('Where are you?')),
          PlaceField(onChanged: (p) => setState(() => _place = p)),
          FieldLabel(t('Note')),
          TextField(
            controller: _note,
            maxLines: 2,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: t('e.g. boat fits 6, have life jackets')),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: t('Phone (optional)'), helperText: t('Only shown to people you help.')),
          ),
          const SizedBox(height: 8),
          Text(t('A new offer replaces your old one.'), style: tt.bodySmall),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: K.surface,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _caps.isEmpty || _place == null || _busy ? null : _post,
              child: Text(_caps.isEmpty ? t('Pick what you can do') : t('Offer help')),
            ),
          ),
        ),
      ),
    );
  }
}
