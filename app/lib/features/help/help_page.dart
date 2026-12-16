import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../ui/map.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'cards.dart';
import 'event_sheet.dart';
import 'need_detail.dart';
import 'need_form.dart';
import 'offer_form.dart';

enum _View { needs, volunteers, map }

/// The Help Board: needs and volunteers in the current crisis.
class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  _View _view = _View.needs;
  bool _showClosed = false;

  void _open(Need n) => Navigator.push(context, MaterialPageRoute(builder: (_) => NeedDetail(needId: n.id)));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final event = store.event;
    final t = Theme.of(context).textTheme;

    if (event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Help')),
        body: EmptyNote(
          icon: Icons.volunteer_activism_outlined,
          title: 'No crisis yet',
          body: 'Start one for your area, or try the demo.',
          action: Column(
            children: [
              FilledButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventForm())),
                child: const Padding(padding: EdgeInsets.symmetric(horizontal: 24), child: Text('New crisis')),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: store.loadDemo, child: const Text('Load demo')),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: InkWell(
          borderRadius: K.r12,
          onTap: () => showEventSheet(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(event.type.icon, color: K.navy, size: 22),
                const SizedBox(width: 8),
                Flexible(child: Text(event.name, overflow: TextOverflow.ellipsis)),
                const Icon(Icons.expand_more, color: K.onSurfaceVariant),
              ],
            ),
          ),
        ),
        actions: [
          if (event.demo)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Pill('Demo', color: K.amber),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NeedForm())),
                    icon: const Icon(Icons.front_hand_rounded),
                    label: const Text('Ask for help'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OfferForm())),
                    icon: Icon(store.myOffer == null ? Icons.handshake_outlined : Icons.check_circle, color: K.navy),
                    label: Text(store.myOffer == null ? 'Offer help' : 'Helping'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_View>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: _View.needs, label: Text('Needs ${store.eventNeeds.where((n) => n.status == NeedStatus.open).length}')),
                  ButtonSegment(value: _View.volunteers, label: Text('Volunteers ${store.activeOffers.length}')),
                  const ButtonSegment(value: _View.map, label: Text('Map')),
                ],
                selected: {_view},
                onSelectionChanged: (s) => setState(() => _view = s.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_view) {
              _View.needs => _needsList(context, t),
              _View.volunteers => _volunteersList(context),
              _View.map => _BoardMap(onOpen: _open),
            },
          ),
        ],
      ),
    );
  }

  Widget _needsList(BuildContext context, TextTheme t) {
    final store = StoreScope.of(context);
    final all = store.sortedNeeds;
    final mine = store.myActiveNeeds;
    final matches = store.matchesForMe.take(3).toList();
    final hidden = {...mine.map((n) => n.id)};
    final active = [
      for (final n in all)
        if (n.status.isActive && !hidden.contains(n.id)) n,
    ];
    final closed = [
      for (final n in all)
        if (!n.status.isActive) n,
    ];

    if (all.isEmpty) {
      return const EmptyNote(icon: Icons.inbox_outlined, title: 'No requests yet', body: 'Requests for help in this crisis show here.');
    }

    Widget card(Need n) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: NeedCard(need: n, onTap: () => _open(n)),
    );

    // A new key when sections appear or go, so the list starts at the top.
    return ListView(
      key: ValueKey('${mine.length}/${matches.length}'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (mine.isNotEmpty) ...[const SectionTitle('Yours'), ...mine.map(card)],
        if (matches.isNotEmpty) ...[const SectionTitle('Fits what you can do'), ...matches.map(card)],
        SectionTitle(mine.isEmpty && matches.isEmpty ? 'Most urgent first' : 'All requests'),
        ...active.map(card),
        if (closed.isNotEmpty)
          TextButton(onPressed: () => setState(() => _showClosed = !_showClosed), child: Text(_showClosed ? 'Hide closed' : 'Show closed (${closed.length})')),
        if (_showClosed) ...closed.map(card),
      ],
    );
  }

  Widget _volunteersList(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.activeOffers;
    final busy = store.busyCounts;
    if (list.isEmpty) {
      return const EmptyNote(icon: Icons.groups_outlined, title: 'No volunteers yet', body: 'People who offer help show here.');
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) => OfferCard(offer: list[i], busy: busy[list[i].userId] ?? 0),
    );
  }
}

class _BoardMap extends StatelessWidget {
  final void Function(Need) onOpen;
  const _BoardMap({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final now = store.now();
    final needs = store.sortedNeeds.where((n) => n.status.isActive).toList().reversed; // most urgent drawn on top
    return Stack(
      children: [
        BaseMap(
          center: LatLng(store.originLat, store.originLng),
          zoom: 14,
          layers: [
            MarkerLayer(
              markers: [
                for (final o in store.activeOffers)
                  Marker(
                    point: LatLng(o.lat, o.lng),
                    width: 26,
                    height: 26,
                    child: Pin(color: K.navy, icon: o.capabilities.isEmpty ? Icons.person : o.capabilities.first.icon),
                  ),
                for (final n in needs)
                  () {
                    final (lat, lng) = store.canSeeExact(n) ? (n.lat, n.lng) : roundForPublic(n.lat, n.lng);
                    final c = n.status == NeedStatus.open ? urgencyColor(urgencyOf(urgencyScore(n, now))) : K.green;
                    return Marker(
                      point: LatLng(lat, lng),
                      width: 32,
                      height: 32,
                      child: GestureDetector(
                        onTap: () => onOpen(n),
                        child: Pin(color: c, icon: n.category.icon, ring: true),
                      ),
                    );
                  }(),
                if (store.hasGps) Marker(point: LatLng(store.originLat, store.originLng), width: 18, height: 18, child: meDot),
              ],
            ),
          ],
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 36,
          child: KCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final (color, label) in [for (final u in Urgency.values) (urgencyColor(u), urgencyLabel(u)), (K.green, 'Taken'), (K.navy, 'Volunteer')])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 10, color: color),
                      const SizedBox(width: 4),
                      Text(label, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
