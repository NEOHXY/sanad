import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../ui/map.dart';
import '../../ui/theme.dart';
import '../../ui/top_bar.dart';
import '../../ui/widgets.dart';
import 'cards.dart';
import 'event_sheet.dart';
import 'need_detail.dart';
import 'need_form.dart';
import 'offer_form.dart';

enum _View { needs, helpers, map }

/// The Help Board: needs and volunteers in the current crisis.
class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  _View _view = _View.needs;
  bool _showClosed = false;

  void _open(Need n) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: n.id)));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final event = store.event;
    final needHelp = store.me?.role == Role.needHelp;

    if (event == null) {
      return SafeArea(
        bottom: false,
        child: PageBody(
          children: [
            const TopBar(),
            Headline(t('No crisis yet')),
            KCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EventForm())),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(t('New crisis')),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: store.demoLoading ? null : store.loadDemo,
                    child: store.demoLoading ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4)) : Text(t('Load demo')),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final open = store.eventNeeds.where((n) => n.status == NeedStatus.open).length;
    Widget chips({bool floating = false}) => SegmentPill<_View>(
      items: [(_View.needs, t('Needs'), open), (_View.helpers, t('Helpers'), store.activeOffers.length), (_View.map, t('Map'), null)],
      value: _view,
      floating: floating,
      onChanged: (v) => setState(() => _view = v),
    );
    final header = [
      const TopBar(),
      Headline(needHelp ? t('What do you need?') : t('Who needs help?')),
      if (needHelp) const _AskHero() else const _HelperHero(),
      const SizedBox(height: 22),
      chips(),
    ];

    // The map fills the screen; the crisis chip and the view chips float on it.
    if (_view == _View.map) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: _BoardMap(onOpen: _open)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EventChip(event: event, now: store.now(), onTap: () => showEventSheet(context)),
                  const SizedBox(height: 12),
                  chips(floating: true),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return SafeArea(bottom: false, child: PageBody(children: [...header, ...(_view == _View.needs ? _needs(context) : _helpers(context))]));
  }

  List<Widget> _needs(BuildContext context) {
    final store = StoreScope.of(context);
    final all = store.sortedNeeds;
    final mine = store.myActiveNeeds;
    final matches = store.matchesForMe.take(3).toList();
    final hidden = {...mine.map((n) => n.id), ...matches.map((n) => n.id)};
    final active = [
      for (final n in all)
        if (n.status.isActive && !hidden.contains(n.id)) n,
    ];
    final closed = [
      for (final n in all)
        if (!n.status.isActive) n,
    ];
    if (all.isEmpty) {
      return [EmptyNote(icon: Icons.inbox_outlined, title: t('No requests yet'))];
    }
    Widget card(Need n) => NeedCard(need: n, onTap: () => _open(n));
    return [
      if (mine.isNotEmpty) KSection(t('Yours'), children: [...mine.map(card)]),
      if (matches.isNotEmpty) KSection(t('Fits what you can do'), children: [...matches.map(card)]),
      KSection(t('Most urgent first'), children: [...active.map(card)]),
      if (closed.isNotEmpty) ...[
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _showClosed = !_showClosed),
          child: Text(_showClosed ? t('Hide closed') : t('Show closed ({n})', {'n': closed.length})),
        ),
        if (_showClosed) KSection(t('Closed'), first: true, children: [...closed.map(card)]),
      ],
    ];
  }

  List<Widget> _helpers(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.activeOffers;
    final busy = store.busyCounts;
    if (list.isEmpty) return [EmptyNote(icon: Icons.groups_outlined, title: t('No helpers yet'))];
    return [
      KSection(
        t('Nearest first'),
        children: [for (final o in list) OfferCard(offer: o, busy: busy[o.userId] ?? 0)],
      ),
    ];
  }
}

/// For people in need: a big red-tinted "Post a need" and quick category buttons.
class _AskHero extends StatelessWidget {
  const _AskHero();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final cats = NeedCategory.orderedFor(store.event?.type).where((c) => c != NeedCategory.other).take(6).toList();
    return KCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: K.red.withValues(alpha: 0.09),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => showNeedSheet(context),
              child: SizedBox(
                height: 60,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.front_hand_rounded, color: K.red),
                    const SizedBox(width: 10),
                    Text(
                      t('Post a need'),
                      style: const TextStyle(fontFamily: K.font, fontSize: 17, fontWeight: FontWeight.w800, color: K.red),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final c in cats)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RoundIconButton(
                      icon: c.icon,
                      label: t(c.label),
                      size: 48,
                      onTap: () => showNeedSheet(context, category: c),
                    ),
                    const SizedBox(height: 6),
                    Text(t(c.label), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: K.onSurfaceVariant)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// For helpers: offer help, or what I'm offering now.
class _HelperHero extends StatelessWidget {
  const _HelperHero();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final o = store.myOffer;
    final tt = Theme.of(context).textTheme;
    void edit() => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const OfferForm()));
    return KCard(
      padding: const EdgeInsets.all(16),
      child: o == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(onPressed: edit, icon: const Icon(Icons.volunteer_activism_rounded), label: Text(t('Offer help'))),
                const SizedBox(height: 4),
                TextButton(onPressed: () => showNeedSheet(context), child: Text(t('I need help myself'))),
              ],
            )
          : Row(
              children: [
                const TintIcon(Icons.check_circle_rounded, color: K.green, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('You are helping'), style: tt.titleMedium),
                      Text(o.capabilities.map((c) => t(c.label)).join(', '), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      MetaLine([
                        t('until {time}', {'time': TimeOfDay.fromDateTime(o.availableUntil).format(context)}),
                      ]),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: edit,
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  child: Text(t('Edit')),
                ),
              ],
            ),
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
    final e = store.event!;
    final points = [for (final n in needs) LatLng(n.lat, n.lng), for (final o in store.activeOffers) LatLng(o.lat, o.lng)];
    return Stack(
      children: [
        BaseMap(
          key: ValueKey(e.id),
          center: LatLng(e.lat, e.lng),
          zoom: 14,
          fitTo: points,
          layers: [
            MarkerLayer(
              markers: [
                for (final o in store.activeOffers)
                  Marker(
                    point: LatLng(o.lat, o.lng),
                    width: 26,
                    height: 26,
                    child: Pin(color: K.accent, outlined: true, icon: o.capabilities.isEmpty ? Icons.person : o.capabilities.first.icon),
                  ),
                for (final n in needs)
                  () {
                    final (lat, lng) = store.canSeeExact(n) ? (n.lat, n.lng) : roundForPublic(n.lat, n.lng);
                    return Marker(
                      point: LatLng(lat, lng),
                      width: 34,
                      height: 34,
                      child: Semantics(
                        button: true,
                        label: needTitle(n),
                        child: GestureDetector(
                          onTap: () => onOpen(n),
                          child: Pin(color: needColor(n, now), icon: n.category.icon, ring: true),
                        ),
                      ),
                    );
                  }(),
                if (store.hasGps) Marker(point: LatLng(store.originLat, store.originLng), width: 18, height: 18, child: meDot),
              ],
            ),
          ],
        ),
        PositionedDirectional(
          start: 12,
          end: 12,
          bottom: 118,
          child: KCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (final (color, icon, label) in [
                  for (final u in Urgency.values) (urgencyColor(u), urgencyIcon(u), urgencyLabel(u)),
                  (K.blue, Icons.directions_run_rounded, 'Taken'),
                  (K.accent, Icons.person_rounded, 'Helper'),
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: color),
                      const SizedBox(width: 4),
                      Text(t(label), style: Theme.of(context).textTheme.bodySmall),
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
