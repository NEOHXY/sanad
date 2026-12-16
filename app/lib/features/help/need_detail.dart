import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../ui/map.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// One need: what, where, who, its history, and the next step.
class NeedDetail extends StatelessWidget {
  final String needId;
  const NeedDetail({super.key, required this.needId});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final n = store.needs[needId];
    if (n == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyNote(icon: Icons.search_off, title: 'Not found'),
      );
    }
    final now = store.now();
    final t = Theme.of(context).textTheme;
    final u = urgencyOf(urgencyScore(n, now));
    final exact = store.canSeeExact(n);
    final (plat, plng) = exact ? (n.lat, n.lng) : roundForPublic(n.lat, n.lng);
    final km = distanceKm(store.originLat, store.originLng, n.lat, n.lng);
    final mine = n.createdById == store.me?.id;
    final helping = n.claimedById != null && n.claimedById == store.me?.id;
    final color = n.status.isActive ? urgencyColor(u) : K.outline;

    return Scaffold(
      appBar: AppBar(title: Text(n.category.label)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 140),
        children: [
          KCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: K.r12),
                      child: Icon(n.category.icon, color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(peopleLabel(n.people), style: t.titleLarge),
                          Text('${n.createdByName} · ${ago(n.createdAt, now)}', style: t.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (n.status.isActive) Pill('${urgencyLabel(u)} urgency', color: color, filled: u == Urgency.critical),
                    Pill(n.status.label, color: statusColor(n.status)),
                    for (final f in n.flags) Pill(f.label, color: K.onSurfaceVariant),
                  ],
                ),
                if (n.note.isNotEmpty) ...[const SizedBox(height: 12), Text(n.note, style: t.bodyLarge)],
              ],
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: K.rCard,
            child: SizedBox(
              height: 180,
              child: BaseMap(
                center: LatLng(plat, plng),
                zoom: 15,
                interactive: false,
                layers: [
                  if (!exact)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: LatLng(plat, plng),
                          radius: 200,
                          useRadiusInMeter: true,
                          color: color.withValues(alpha: 0.15),
                          borderColor: color,
                          borderStrokeWidth: 1.5,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(plat, plng),
                        width: 32,
                        height: 32,
                        child: Pin(color: color, icon: n.category.icon),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(exact ? '${distanceLabel(km)} from you · exact place' : 'About ${distanceLabel(km)} from you · shown to within 200 m', style: t.bodySmall),
          if (n.phone != null) ...[
            const SizedBox(height: 12),
            if (exact)
              KCard(
                onTap: () => launchUrl(Uri(scheme: 'tel', path: n.phone)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.call_outlined, color: K.navy),
                    const SizedBox(width: 12),
                    Expanded(child: Text(n.phone!, style: t.bodyLarge)),
                    Text('Call', style: t.labelLarge?.copyWith(color: K.navy)),
                  ],
                ),
              )
            else
              Text('Phone number shows after you take this.', style: t.bodySmall),
          ],
          if (n.status == NeedStatus.open && !helping) ...[const SectionTitle('Best volunteers'), ..._matches(context, n)],
          const SectionTitle('History'),
          KCard(
            child: Column(
              children: [
                for (final (i, h) in n.history.reversed.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                    child: Row(
                      children: [
                        Icon(Icons.circle, size: 10, color: i == 0 ? statusColor(h.status) : K.outlineVariant),
                        const SizedBox(width: 12),
                        Expanded(child: Text('${h.status.label} · ${h.byName}', style: t.bodyMedium)),
                        Text(ago(h.at, now), style: t.bodySmall),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _Actions(need: n, mine: mine, helping: helping),
    );
  }

  List<Widget> _matches(BuildContext context, Need n) {
    final store = StoreScope.of(context);
    final t = Theme.of(context).textTheme;
    final list = store.matchesFor(n);
    if (list.isEmpty) return [Text('No free volunteer with the right skills nearby yet.', style: t.bodySmall)];
    return [
      for (final m in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: KCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: K.navySoft,
                  child: Icon((m.fits.isEmpty ? m.offer.capabilities : m.fits).first.icon, size: 18, color: K.navy),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.offer.name, style: t.titleMedium),
                      Text((m.fits.isEmpty ? m.offer.capabilities : m.fits).map((c) => c.label).join(', '), style: t.bodySmall),
                    ],
                  ),
                ),
                Text(distanceLabel(m.km), style: t.bodyMedium),
              ],
            ),
          ),
        ),
    ];
  }
}

class _Actions extends StatelessWidget {
  final Need need;
  final bool mine;
  final bool helping;
  const _Actions({required this.need, required this.mine, required this.helping});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    Future<void> go(NeedStatus to, String msg) async {
      if (await store.moveNeed(need, to) && context.mounted) toast(context, msg);
    }

    final buttons = <Widget>[];
    switch (need.status) {
      case NeedStatus.open when !mine:
        buttons.add(FilledButton(onPressed: () => go(NeedStatus.claimed, 'You took this. Go safely.'), child: const Text("I'll go")));
      case NeedStatus.claimed when helping:
        buttons.add(FilledButton(onPressed: () => go(NeedStatus.onTheWay, 'Marked on the way'), child: const Text('On the way')));
        buttons.add(OutlinedButton(onPressed: () => go(NeedStatus.done, 'Marked done. Thank you.'), child: const Text('Done')));
      case NeedStatus.onTheWay when helping:
        buttons.add(FilledButton(onPressed: () => go(NeedStatus.done, 'Marked done. Thank you.'), child: const Text('Done')));
      default:
        break;
    }
    if (mine && need.status.isActive) {
      buttons.add(OutlinedButton(onPressed: () => go(NeedStatus.done, 'Marked done'), child: const Text('I got help')));
    }

    final links = <Widget>[
      if (helping && need.status.isActive) TextButton(onPressed: () => go(NeedStatus.open, 'Released. Others can take it.'), child: const Text("I can't go")),
      if (mine && need.status.isActive)
        TextButton(
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Cancel this request?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                  TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel it')),
                ],
              ),
            );
            if (ok == true) await go(NeedStatus.cancelled, 'Request cancelled');
          },
          child: const Text('Cancel request'),
        ),
    ];

    if (buttons.isEmpty && links.isEmpty) return const SizedBox.shrink();
    return SafeArea(
      child: Container(
        color: K.surface,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (buttons.isNotEmpty)
              Row(
                children: [
                  for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: b)],
                ],
              ),
            if (links.isNotEmpty) Row(mainAxisAlignment: MainAxisAlignment.center, children: links),
          ],
        ),
      ),
    );
  }
}
