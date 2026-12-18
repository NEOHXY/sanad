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

/// "about 20 min" while a helper is on the way with a time, then "Should
/// be there now"; null otherwise.
String? etaText(Need n, DateTime now) => switch (etaMinutesLeft(n, now)) {
  null => null,
  0 => t('Should be there now'),
  final m => t('about {n} min', {'n': m}),
};

/// The SMS a helper sends the person they are going to.
String onMyWayMessage({required int? minutes, required String ref, required String name}) => [
  minutes != null && minutes > 0 ? t("I'm on my way. About {n} min.", {'n': minutes}) : t("I'm on my way."),
  t('Ref {code}', {'code': ref}),
  if (name.isNotEmpty) '- $name',
].join('\n');

String peopleText(int n) => n == 1 ? t('1 person') : t('{n} people', {'n': n});

String agoText(DateTime at, DateTime now) {
  final m = now.difference(at).inMinutes;
  if (m < 1) return t('just now');
  if (m < 60) return t('{n} min ago', {'n': m});
  final h = m ~/ 60;
  if (h < 24) return t('{n} h ago', {'n': h});
  return t('{n} d ago', {'n': h ~/ 24});
}

/// One need in a list: the category in its status colour, who is at risk,
/// distance and time, and "I'll go" or the status on the right.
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
    // A pastel row, as in the template's inbox: the colour says how urgent.
    return Material(
      color: needTint(need, now),
      borderRadius: K.rCard,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(icon: need.category.icon, color: closed ? K.outline : color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(needTitle(need), style: tt.titleMedium?.copyWith(color: closed ? K.onSurfaceVariant : K.onSurface)),
                    // The need itself first, in full or nearly; the risk flags after it, smaller.
                    if (need.note.isNotEmpty)
                      Text(
                        need.note,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(color: closed ? K.onSurfaceVariant : K.onSurface),
                      ),
                    if (need.signs.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.emergency_rounded, size: 15, color: K.red),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                need.signs.map((s) => t(s.label)).join(' · '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodySmall?.copyWith(color: K.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (need.flags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, size: 15, color: K.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(child: Text(listText(need.flags.map((f) => t(f.label))), style: tt.bodySmall)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 6),
                    MetaLine([
                      distanceLabel(store.kmTo(need.lat, need.lng)),
                      agoText(need.createdAt, now),
                      withWho,
                      etaText(need, now) ?? '',
                    ], color: K.onSurfaceVariant),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (canGo) _GoPill(need: need) else StatusChip(label: t(needStatusLabel(need, now)), icon: needStatusIcon(need, now), color: color, white: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round "photo" for a row: the icon in white on a solid colour, like the
/// template's "Match 3 people".
class Avatar extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const Avatar({super.key, required this.icon, required this.color, this.size = 52});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, color: Colors.white, size: size * 0.46),
  );
}

/// Dark "I'll go" pill: claims the need in one tap.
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
        white: true,
      ),
      const SizedBox(height: 10),
      SizedBox(
        // 48 dp, Android's smallest touch size.
        height: 48,
        child: FilledButton(
          // White on the pastel row, like the template's tags. Rescue Red is
          // kept for each screen's main action, so the list doesn't turn red.
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: K.onSurface,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          onPressed: () async {
            final store = StoreScope.read(context);
            final messenger = ScaffoldMessenger.of(context);
            final ok = await store.moveNeed(need, NeedStatus.claimed);
            ok ? toastUndo(messenger, t('You took this. Go safely.'), () => store.giveBack(need)) : toastOn(messenger, t('Someone already took this.'));
          },
          child: Text(t('I\'ll go'), style: const TextStyle(fontSize: 15.5)),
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
      color: K.tintLilac,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Avatar(icon: offer.capabilities.isEmpty ? Icons.person_rounded : offer.capabilities.first.icon, color: K.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mine ? '${offer.name} (${t('you')})' : offer.name, style: tt.titleMedium, overflow: TextOverflow.ellipsis),
                Text(listText(offer.capabilities.map((c) => t(c.label))), style: tt.bodyMedium),
                const SizedBox(height: 6),
                MetaLine([
                  distanceLabel(store.kmTo(offer.lat, offer.lng)),
                  t('up to {n} km', {'n': offer.radiusKm.round()}),
                ], color: K.onSurfaceVariant),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (busy > 0)
            StatusChip(label: t('Busy · {n}', {'n': busy}), icon: Icons.directions_run_rounded, color: K.blue, white: true)
          else
            StatusChip(label: t('Free'), icon: Icons.check_circle_rounded, color: K.green, white: true),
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
            // Words say where; the raw numbers meant nothing to people.
            child: Text(t(_source), style: tt.bodyLarge),
          ),
          Text(t('Change'), style: tt.labelLarge?.copyWith(color: K.accentInk)),
        ],
      ),
    );
  }
}

extension StoreDistance on AppStore {
  double kmTo(double lat, double lng) => distanceKm(originLat, originLng, lat, lng);
}

/// A small request card for the row over the Help map: the need type and its
/// status (icon and word), the note, and "distance · people". It takes the
/// distance as text, so it needs no store.
class MiniNeedCard extends StatelessWidget {
  final Need need;
  final String distance;
  final DateTime now;
  final VoidCallback onTap;
  const MiniNeedCard({super.key, required this.need, required this.distance, required this.now, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final color = needColor(need, now);
    Widget meta(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: K.outline),
        const SizedBox(width: 4),
        Flexible(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(size: 12.5)),
        ),
      ],
    );
    // As in the template's "Conversations": a tag on top, the words, and
    // small grey facts with their icons.
    return SizedBox(
      width: 220,
      child: DecoratedBox(
        decoration: const BoxDecoration(borderRadius: K.rCard, boxShadow: K.shadow),
        child: Material(
          color: Colors.white,
          borderRadius: K.rCard,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Pill(t(needStatusLabel(need, now)), color: color, icon: needStatusIcon(need, now)),
                      const Spacer(),
                      Icon(need.category.icon, size: 20, color: ink(color)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(need.note.isEmpty ? needTitle(need) : need.note, maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.bodyLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [meta(Icons.near_me_outlined, distance), meta(Icons.people_outline_rounded, peopleText(need.people))],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sideways row of request cards. All cards share the tallest one's
/// height, which grows with the phone's text size. Empty: nothing at all.
class NeedStrip extends StatelessWidget {
  final List<Need> needs;
  final Widget Function(Need) card;
  const NeedStrip({super.key, required this.needs, required this.card});

  @override
  Widget build(BuildContext context) {
    if (needs.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      clipBehavior: Clip.none,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, n) in needs.indexed) ...[if (i > 0) const SizedBox(width: 12), card(n)],
          ],
        ),
      ),
    );
  }
}

/// Filter chips to switch views, each with an optional count in a small
/// box. The chosen one is filled Rescue Red with white words, like the
/// template's chosen tab. The others are white: with a hairline on a page,
/// or with a soft shadow over the map.
class SegmentPill<T> extends StatelessWidget {
  final List<(T, String, int?)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final bool floating;
  const SegmentPill({super.key, required this.items, required this.value, required this.onChanged, this.floating = false});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      children: [
        for (final (i, (v, label, count)) in items.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          _FilterChip(label: label, count: count, selected: v == value, floating: floating, onTap: () => onChanged(v)),
        ],
      ],
    ),
  );
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final bool floating;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.count, required this.selected, required this.floating, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : K.onSurface;
    final badgeBg = selected ? Colors.white.withValues(alpha: 0.2) : K.surfaceMid;
    final content = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: K.r12,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(14, 5, count == null ? 14 : 5, 5),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(fontFamily: K.font, fontSize: 14.5, fontWeight: FontWeight.w400, color: fg),
                ),
                if (count != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: badgeBg, borderRadius: K.r8),
                    child: Text(
                      '$count',
                      style: TextStyle(fontFamily: K.font, fontSize: 13, fontWeight: FontWeight.w500, color: fg),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: count == null ? label : '$label $count',
      onTap: onTap,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: K.fast,
          curve: K.curve,
          decoration: BoxDecoration(
            color: selected ? K.accent : Colors.white,
            borderRadius: K.r12,
            border: floating || selected ? null : Border.all(color: K.outlineVariant),
            boxShadow: floating && !selected ? K.shadow : null,
          ),
          child: content,
        ),
      ),
    );
  }
}
