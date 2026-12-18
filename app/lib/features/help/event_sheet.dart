import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'cards.dart';

/// Pick which crisis you are looking at, or start a new one.
Future<void> showEventSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (c) {
    final store = StoreScope.of(c);
    final tt = Theme.of(c).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('Crisis'), style: tt.headlineSmall),
            const SizedBox(height: 8),
            for (final e in store.sortedEvents)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(e.type.icon, color: e.id == store.eventId ? K.accent : K.onSurfaceVariant),
                title: Text(e.name),
                subtitle: Text([t(e.type.label), if (e.area.isNotEmpty) e.area].join(' · ')),
                trailing: e.id == store.eventId ? const Icon(Icons.check_rounded, color: K.accent) : null,
                onTap: () {
                  store.selectEvent(e.id);
                  Navigator.pop(c);
                },
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(c);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const EventForm()));
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(t('New crisis')),
            ),
          ],
        ),
      ),
    );
  },
);

class EventForm extends StatefulWidget {
  const EventForm({super.key});

  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<EventForm> {
  CrisisType _type = CrisisType.flood;
  final _name = TextEditingController();
  final _area = TextEditingController();
  LatLng? _place;

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    super.dispose();
  }

  bool get _ready => _name.text.trim().isNotEmpty && _place != null;

  Future<void> _save() async {
    await StoreScope.read(context).addEvent(name: _name.text, type: _type, area: _area.text, lat: _place!.latitude, lng: _place!.longitude);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('New crisis'))),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      children: [
        FieldLabel(t('What happened?')),
        for (final g in CrisisGroup.values) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4, bottom: 8),
            child: Text(t(g.label), style: metaStyle(color: K.onSurfaceVariant)),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in CrisisType.values.where((x) => x.group == g))
                ChoiceChip(
                  avatar: Icon(c.icon, size: 18, color: _type == c ? K.accent : K.onSurfaceVariant),
                  label: Text(t(c.label)),
                  selected: _type == c,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _type = c),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        FieldLabel(t('Name')),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: t('e.g. Taman Melati {type}', {'type': t(_type.label).toLowerCase()})),
          onChanged: (_) => setState(() {}),
        ),
        FieldLabel(t('Area')),
        TextField(
          controller: _area,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: t('e.g. Alor Gajah, Melaka')),
        ),
        FieldLabel(t('Centre of the area')),
        PlaceField(onChanged: (p) => setState(() => _place = p)),
      ],
    ),
    bottomNavigationBar: SafeArea(
      child: Container(
        color: K.surface,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _ready ? _save : null, child: Text(t('Start'))),
        ),
      ),
    ),
  );
}
