import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/store.dart';
import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'location_picker.dart';

String needTitle(Need n) => '${t(n.category.label)} · ${peopleText(n.people)}';

String peopleText(int n) => n == 1 ? t('1 person') : t('{n} people', {'n': n});

String agoText(DateTime at, DateTime now) {
  final m = now.difference(at).inMinutes;
  if (m < 1) return t('just now');
  if (m < 60) return t('{n} min ago', {'n': m});
  final h = m ~/ 60;
  if (h < 24) return t('{n} h ago', {'n': h});
  return t('{n} d ago', {'n': h ~/ 24});
}

/// One need in a list: a status bar on the left, the category, who is at
/// risk, distance and time, and "I'll go" or the status on the right.
class NeedCard extends StatelessWidget {
  final Need need;
  final VoidCallback onTap;
  const NeedCard({super.key, required this.need, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final now = store.now();
    final tt = Theme.of(context).textTheme;
    final color = needColor(need, now);
    final closed = !need.status.isActive;
    final canGo = need.status == NeedStatus.open && need.createdById != store.me?.id;
    final withWho = need.claimedByName != null && need.status.isActive
        ? (need.claimedById == store.me?.id ? t('with you') : t('with {name}', {'name': need.claimedByName}))
        : '';
    return KCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 14, 12, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TintIcon(need.category.icon, color: closed ? K.outline : color, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(needTitle(need), style: tt.titleMedium?.copyWith(color: closed ? K.onSurfaceVariant : K.onSurface)),
                          if (need.flags.isNotEmpty)
                            Text(need.flags.map((f) => t(f.label)).join(', '), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
                          if (need.note.isNotEmpty) Text(need.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodySmall),
                          const SizedBox(height: 6),
                          MonoLine([distanceLabel(store.kmTo(need.lat, need.lng)), agoText(need.createdAt, now), withWho]),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (canGo) _GoPill(need: need) else StatusChip(label: t(needStatusLabel(need, now)), icon: needStatusIcon(need, now), color: color),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Navy "I'll go" pill: claims the need in one tap.
class _GoPill extends StatelessWidget {
  final Need need;
  const _GoPill({required this.need});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      StatusChip(
        label: t(needStatusLabel(need, StoreScope.of(context).now())),
        icon: needStatusIcon(need, StoreScope.of(context).now()),
        color: needColor(need, StoreScope.of(context).now()),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 40,
        child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
          onPressed: () async {
            final ok = await StoreScope.read(context).moveNeed(need, NeedStatus.claimed);
            if (context.mounted) toast(context, ok ? t('You took this. Go safely.') : t('Someone already took this.'));
          },
          child: Text(t('I\'ll go'), style: const TextStyle(fontSize: 14)),
        ),
      ),
    ],
  );
}

/// One volunteer in a list.
class OfferCard extends StatelessWidget {
  final Offer offer;
  final int busy;
  const OfferCard({super.key, required this.offer, required this.busy});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final mine = offer.userId == store.me?.id;
    return KCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TintIcon(offer.capabilities.isEmpty ? Icons.person_rounded : offer.capabilities.first.icon, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mine ? '${offer.name} (${t('you')})' : offer.name, style: tt.titleMedium, overflow: TextOverflow.ellipsis),
                Text(offer.capabilities.map((c) => t(c.label)).join(', '), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
                const SizedBox(height: 6),
                MonoLine([
                  distanceLabel(store.kmTo(offer.lat, offer.lng)),
                  t('up to {n} km', {'n': offer.radiusKm.round()}),
                ]),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (busy > 0)
            StatusChip(label: t('Busy · {n}', {'n': busy}), icon: Icons.directions_run_rounded, color: K.blue)
          else
            StatusChip(label: t('Free'), icon: Icons.check_circle_rounded, color: K.green),
        ],
      ),
    );
  }
}

/// Where a need or offer is. Starts at the phone's GPS if it can, else the
/// crisis area; the user can move the pin.
class PlaceField extends StatefulWidget {
  final ValueChanged<LatLng> onChanged;
  final LatLng? initial;
  const PlaceField({super.key, required this.onChanged, this.initial});

  @override
  State<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends State<PlaceField> {
  LatLng? _point;
  String _source = 'Finding you...';

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _point = widget.initial;
      _source = 'Pinned on map';
    } else {
      _start();
    }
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
    final tt = Theme.of(context).textTheme;
    return KCard(
      onTap: _pick,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
      child: Row(
        children: [
          const TintIcon(Icons.my_location_rounded, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t(_source), style: tt.bodyLarge),
                if (_point != null) Text('${_point!.latitude.toStringAsFixed(5)}, ${_point!.longitude.toStringAsFixed(5)}', style: monoCaps()),
              ],
            ),
          ),
          Text(t('Change'), style: tt.labelLarge?.copyWith(color: K.blue)),
        ],
      ),
    );
  }
}

extension StoreDistance on AppStore {
  double kmTo(double lat, double lng) => distanceKm(originLat, originLng, lat, lng);
}

/// The segmented pill used to switch views: the chosen one is a navy pill.
class SegmentPill<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  const SegmentPill({super.key, required this.items, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: K.glass,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: K.glassEdge),
    ),
    child: Row(
      children: [
        for (final (v, label) in items)
          Expanded(
            child: Semantics(
              button: true,
              selected: v == value,
              child: InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () => onChanged(v),
                child: AnimatedContainer(
                  duration: K.fast,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: v == value ? K.navy : Colors.transparent, borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: v == value ? Colors.white : K.onSurfaceVariant),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
