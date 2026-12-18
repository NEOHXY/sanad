import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/codes.dart';
import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../domain/triage.dart';
import '../../l10n/strings.dart';
import '../../ui/map.dart';
import '../../ui/ref_tag.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'cards.dart';

/// One need: a map on top, a status timeline, contact once claimed, the best
/// helpers, its history, and the next step.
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
        body: EmptyNote(icon: Icons.search_off_rounded, title: t('Not found')),
      );
    }
    final now = store.now();
    final tt = Theme.of(context).textTheme;
    final exact = store.canSeeExact(n);
    final (plat, plng) = exact ? (n.lat, n.lng) : roundForPublic(n.lat, n.lng);
    final mine = n.createdById == store.me?.id;
    final helping = n.claimedById != null && n.claimedById == store.me?.id;
    final color = needColor(n, now);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        // See-through over the map; solid once the card scrolls under it, so
        // the back button and status bar never sit on top of text.
        backgroundColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.scrolledUnder) ? Colors.white : Colors.transparent),
        leading: Padding(
          padding: const EdgeInsets.all(4),
          child: RoundIconButton(icon: Icons.arrow_back_rounded, label: t('Back'), size: 48, onTap: () => Navigator.pop(context)),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 320,
            child: BaseMap(
              center: LatLng(plat, plng),
              zoom: 15.5,
              interactive: false,
              // The card below overlaps the map by 36.
              creditGap: 36,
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
                      width: 36,
                      height: 36,
                      child: Pin(color: color, icon: n.category.icon, ring: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // A white sheet that curves over the bottom of the map.
          Transform.translate(
            offset: const Offset(0, -36),
            child: Container(
              decoration: const BoxDecoration(
                color: K.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                boxShadow: [BoxShadow(color: Color(0x14151A14), blurRadius: 24, offset: Offset(0, -6))],
              ),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      TintIcon(n.category.icon, color: color, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t(n.category.label),
                          style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: color),
                        ),
                      ),
                      StatusChip(label: t(needStatusLabel(n, now)), icon: needStatusIcon(n, now), color: color),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Lead with what is needed, as the pin card does.
                  // A long note (from a phone call) reads better a size smaller.
                  Text(n.note.isNotEmpty ? n.note : peopleText(n.people), style: n.note.length > 80 ? tt.titleLarge : tt.headlineMedium),
                  if (n.note.isNotEmpty) ...[const SizedBox(height: 6), Text(peopleText(n.people), style: tt.titleMedium?.copyWith(color: K.onSurfaceVariant))],
                  if (n.flags.isNotEmpty || n.signs.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final s in DangerSign.values.where(n.signs.contains)) Pill(t(s.label), color: K.red, icon: Icons.emergency_rounded),
                        for (final f in n.flags) Pill(t(f.label), color: K.onSurfaceVariant, icon: Icons.warning_amber_rounded),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: K.accentSoft,
                        child: Text(
                          n.createdByName.isEmpty ? '?' : n.createdByName[0].toUpperCase(),
                          style: tt.titleMedium?.copyWith(color: K.accentInk, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t('Posted by'), style: metaStyle(color: K.accentInk)),
                            Text(
                              mine ? '${ownDirection(n.createdByName)} (${t('you')})' : ownDirection(n.createdByName),
                              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      MetaLine([agoText(n.createdAt, now)]),
                    ],
                  ),
                  const SizedBox(height: 20),
                  KCard(child: _Timeline(need: n)),
                  if (etaText(n, now) case final eta?) ...[const SizedBox(height: 12), _EtaCard(need: n, eta: eta, helping: helping && exact)],
                  const SizedBox(height: 12),
                  KCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(exact ? Icons.place_rounded : Icons.blur_circular_rounded, color: exact ? K.accent : K.outline),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(exact ? t('Exact place') : t('Within 200 m'), style: tt.titleSmall),
                              MetaLine([
                                t('{d} from you', {'d': distanceLabel(store.kmTo(n.lat, n.lng))}),
                              ]),
                            ],
                          ),
                        ),
                        if (!exact) InfoButton(title: t('Within 200 m'), message: t('The exact place and phone show only to the helper who takes this.')),
                      ],
                    ),
                  ),
                  if (exact && n.phone != null && !mine) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => launchUrl(Uri(scheme: 'tel', path: n.phone)),
                            icon: const Icon(Icons.call_rounded),
                            label: Text(t('Call')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => launchUrl(Uri(scheme: 'sms', path: n.phone)),
                            icon: const Icon(Icons.sms_rounded),
                            label: Text(t('SMS')),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (n.status == NeedStatus.open && !helping) KSection(t('Best helpers'), children: _matches(context, n)),
                  KSection(
                    t('History'),
                    trailing: RefTag(n.id),
                    children: [
                      KGroup(
                        children: [
                          for (final h in n.history.reversed)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                children: [
                                  Expanded(child: Text('${t(h.status.label)} · ${ownDirection(h.byName)}', style: tt.bodyMedium)),
                                  MetaLine([agoText(h.at, now)]),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _Actions(need: n, mine: mine, helping: helping),
    );
  }

  List<Widget> _matches(BuildContext context, Need n) {
    final store = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final list = store.matchesFor(n);
    if (list.isEmpty) return [Text(t('No free helper with the right skills nearby yet.'), style: tt.bodySmall)];
    return [
      KGroup(
        children: [
          for (final m in list)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  TintIcon((m.fits.isEmpty ? m.offer.capabilities : m.fits).first.icon, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ownDirection(m.offer.name), style: tt.titleMedium),
                        Text(listText((m.fits.isEmpty ? m.offer.capabilities : m.fits).map((c) => t(c.label))), style: tt.bodySmall),
                      ],
                    ),
                  ),
                  MetaLine([distanceLabel(m.km)]),
                ],
              ),
            ),
        ],
      ),
    ];
  }
}

/// open → claimed → on the way → done, as dots on a line.
class _Timeline extends StatelessWidget {
  final Need need;
  const _Timeline({required this.need});

  @override
  Widget build(BuildContext context) {
    const steps = [NeedStatus.open, NeedStatus.claimed, NeedStatus.onTheWay, NeedStatus.done];
    final cancelled = need.status == NeedStatus.cancelled;
    final at = cancelled ? -1 : steps.indexOf(need.status);
    final colour = cancelled ? K.outline : (need.status == NeedStatus.done ? K.green : K.blue);
    if (cancelled) {
      return Row(
        children: [
          const Icon(Icons.history_rounded, color: K.outline),
          const SizedBox(width: 10),
          Text(t('Cancelled'), style: Theme.of(context).textTheme.titleSmall?.copyWith(color: K.outline)),
        ],
      );
    }
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= at ? colour : Colors.white,
                  border: Border.all(color: i <= at ? colour : K.outlineVariant, width: 2),
                ),
                child: i < at ? const Icon(Icons.check_rounded, size: 10, color: Colors.white) : null,
              ),
              if (i < steps.length - 1) Expanded(child: Container(height: 2, color: i < at ? colour : K.surfaceHigh)),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < steps.length; i++)
              Expanded(
                child: Text(
                  t(steps[i].label),
                  textAlign: i == 0 ? TextAlign.start : (i == steps.length - 1 ? TextAlign.end : TextAlign.center),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(color: i == at ? K.onSurface : K.outline),
                ),
              ),
          ],
        ),
      ],
    );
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

    const big = Size(0, 58);
    final buttons = <Widget>[];
    switch (need.status) {
      case NeedStatus.open when !mine:
        buttons.add(
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: big),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              if (await store.moveNeed(need, NeedStatus.claimed)) toastUndo(messenger, t('You took this. Go safely.'), () => store.giveBack(need));
            },
            child: ButtonLabel(Icons.directions_run_rounded, t('I\'ll go')),
          ),
        );
      case NeedStatus.claimed when helping:
        buttons.add(
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: big),
            onPressed: () async {
              final minutes = await askEta(context);
              if (minutes == null || !context.mounted) return;
              if (await store.moveNeed(need, NeedStatus.onTheWay, etaMinutes: minutes) && context.mounted) toast(context, t('Marked on the way'));
            },
            child: ButtonLabel(Icons.near_me_rounded, t('On the way')),
          ),
        );
      case NeedStatus.onTheWay when helping:
        buttons.add(
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: big),
            onPressed: () => go(NeedStatus.done, t('Marked done. Thank you.')),
            child: ButtonLabel(Icons.check_circle_rounded, t('Mark done')),
          ),
        );
      default:
        break;
    }
    if (mine && need.status.isActive) {
      buttons.add(
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: big),
          onPressed: () => go(NeedStatus.done, t('Marked done')),
          child: ButtonLabel(Icons.check_circle_rounded, t('I got help')),
        ),
      );
    }

    final links = <Widget>[
      if (need.status == NeedStatus.claimed && helping)
        TextButton(onPressed: () => go(NeedStatus.done, t('Marked done. Thank you.')), child: Text(t('Mark done'))),
      if (helping && need.status.isActive) TextButton(onPressed: () => go(NeedStatus.open, t('Released. Others can take it.')), child: Text(t('I can\'t go'))),
      if (mine && need.status.isActive)
        TextButton(
          onPressed: () async {
            final ok = await showModalBottomSheet<bool>(
              context: context,
              builder: (c) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(t('Cancel this request?'), style: Theme.of(c).textTheme.headlineSmall),
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: K.red),
                        onPressed: () => Navigator.pop(c, true),
                        child: Text(t('Cancel it')),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Keep it'))),
                    ],
                  ),
                ),
              ),
            );
            if (ok == true) await go(NeedStatus.cancelled, t('Request cancelled'));
          },
          child: Text(t('Cancel request'), style: const TextStyle(color: K.red)),
        ),
    ];

    if (buttons.isEmpty && links.isEmpty) return const SizedBox.shrink();
    return SafeArea(
      child: Container(
        color: K.surface,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (buttons.isNotEmpty)
              Row(
                children: [
                  for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: b)],
                ],
              ),
            // Wraps rather than overflows when the words are long (Malay).
            if (links.isNotEmpty) Wrap(alignment: WrapAlignment.center, spacing: 8, children: links),
          ],
        ),
      ),
    );
  }
}

/// "About how long?": 10, 20, 30 or 60 minutes, or 0 for "Not sure". Null
/// when the sheet is closed without a pick.
Future<int?> askEta(BuildContext context) => showModalBottomSheet<int>(
  context: context,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t('About how long?'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final m in const [10, 20, 30, 60]) ActionChip(label: Text(t('{n} min', {'n': m})), onPressed: () => Navigator.pop(context, m)),
              ActionChip(label: Text(t('Not sure')), onPressed: () => Navigator.pop(context, 0)),
            ],
          ),
        ],
      ),
    ),
  ),
);

/// While a helper is on the way with a time: "On the way", "about 20 min ·
/// with Nadia", and for the helper a button to text the person.
class _EtaCard extends StatelessWidget {
  final Need need;
  final String eta;
  final bool helping;
  const _EtaCard({required this.need, required this.eta, required this.helping});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final phone = need.phone;
    return KCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.near_me_rounded, color: K.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('On the way'), style: tt.titleSmall),
                    MetaLine([
                      eta,
                      if (need.claimedByName != null) helping ? t('with you') : t('with {name}', {'name': need.claimedByName}),
                    ]),
                  ],
                ),
              ),
            ],
          ),
          if (helping && phone != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                smsUri(
                  onMyWayMessage(minutes: etaMinutesLeft(need, store.now()), ref: refCode(need.id), name: store.me?.name ?? ''),
                  to: phone,
                ),
              ),
              icon: const Icon(Icons.sms_rounded),
              label: Text(t('Text them')),
            ),
          ],
        ],
      ),
    );
  }
}
