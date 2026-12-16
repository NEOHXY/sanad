import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/store.dart';
import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'location_picker.dart';

/// One need in a list.
class NeedCard extends StatelessWidget {
  final Need need;
  final VoidCallback onTap;
  const NeedCard({super.key, required this.need, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final now = store.now();
    final u = urgencyOf(urgencyScore(need, now));
    final km = distanceKm(store.originLat, store.originLng, need.lat, need.lng);
    final t = Theme.of(context).textTheme;
    final closed = !need.status.isActive;
    final color = closed ? K.outline : urgencyColor(u);
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: K.r12),
            child: Icon(need.category.icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('${need.category.label} · ${peopleLabel(need.people)}', style: t.titleMedium?.copyWith(color: closed ? K.inkSoft : K.ink)),
                    ),
                    if (need.status == NeedStatus.open)
                      Tag(urgencyLabel(u), color: color, filled: u == Urgency.critical)
                    else
                      Tag(need.status.label, color: statusColor(need.status)),
                  ],
                ),
                if (need.note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    need.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(color: K.inkSoft),
                  ),
                ],
                if (need.flags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: [for (final f in need.flags) Tag(f.label, color: K.inkSoft)]),
                ],
                const SizedBox(height: 6),
                Text(
                  [
                    distanceLabel(km),
                    ago(need.createdAt, now),
                    if (need.claimedByName != null && need.status.isActive) need.claimedById == store.me?.id ? 'with you' : 'with ${need.claimedByName}',
                  ].join(' · '),
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One volunteer offer in a list.
class OfferCard extends StatelessWidget {
  final Offer offer;
  final int busy;
  const OfferCard({super.key, required this.offer, required this.busy});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final km = distanceKm(store.originLat, store.originLng, offer.lat, offer.lng);
    final t = Theme.of(context).textTheme;
    final mine = offer.userId == store.me?.id;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: K.accentSoft,
            child: Icon(offer.capabilities.isEmpty ? Icons.person : offer.capabilities.first.icon, color: K.accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(mine ? '${offer.name} (you)' : offer.name, style: t.titleMedium, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 8),
                    if (busy > 0) Tag('Busy · $busy', color: K.accent) else const Tag('Free', color: K.green),
                  ],
                ),
                const SizedBox(height: 2),
                Text(offer.capabilities.map((c) => c.label).join(', '), style: t.bodyMedium?.copyWith(color: K.inkSoft)),
                const SizedBox(height: 4),
                Text('${distanceLabel(km)} away · goes up to ${offer.radiusKm.round()} km', style: t.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where a need or offer is. Starts at the phone's GPS if it can, else the
/// crisis area; the user can move the pin.
class PlaceField extends StatefulWidget {
  final ValueChanged<LatLng> onChanged;
  const PlaceField({super.key, required this.onChanged});

  @override
  State<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends State<PlaceField> {
  LatLng? _point;
  String _source = 'Finding you…';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final store = StoreScope.read(context);
    final pos = await store.currentPosition();
    if (!mounted || _point != null) return;
    if (pos != null) {
      _set(LatLng(pos.$1, pos.$2), 'Your location');
    } else {
      _set(LatLng(store.originLat, store.originLng), 'Crisis area · move the pin');
    }
  }

  void _set(LatLng p, String source) {
    setState(() {
      _point = p;
      _source = source;
    });
    widget.onChanged(p);
  }

  Future<void> _pick() async {
    final store = StoreScope.read(context);
    final p = await LocationPicker.pick(context, _point ?? LatLng(store.originLat, store.originLng));
    if (p != null) _set(p, 'Pinned on map');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Panel(
      onTap: _pick,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.place_outlined, color: K.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_source, style: t.bodyLarge),
                if (_point != null) Text('${_point!.latitude.toStringAsFixed(5)}, ${_point!.longitude.toStringAsFixed(5)}', style: t.bodySmall),
              ],
            ),
          ),
          Text('Change', style: t.labelLarge?.copyWith(color: K.accent)),
        ],
      ),
    );
  }
}

/// Section label used inside forms.
class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

extension StoreDistance on AppStore {
  double kmTo(double lat, double lng) => distanceKm(originLat, originLng, lat, lng);
}
