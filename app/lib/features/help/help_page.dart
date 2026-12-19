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
import '../updates/qr_share.dart';
import '../updates/updates_page.dart' show openScan;
import 'call_page.dart';
import 'cards.dart';
import 'event_sheet.dart';
import 'need_detail.dart';
import 'need_form.dart';
import 'need_sheet.dart';
import 'offer_form.dart';

enum _Filter { all, critical, urgent, helpers }

/// The Help Board, map first: the map fills the screen, white chips filter
/// it, a row of request cards rides above the sheet, and a white sheet slides
/// up with the list.
class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  static const _sheetStart = 0.32;

  _Filter _filter = _Filter.all;
  bool _showClosed = false;
  final _map = MapController();
  final _sheet = DraggableScrollableController();

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  void _open(Need n) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: n.id)));

  Urgency _urgency(Need n, DateTime now) => urgencyOf(urgencyScore(n, now));

  bool _shows(Need n, DateTime now) => switch (_filter) {
    _Filter.all => true,
    _Filter.critical => _urgency(n, now) == Urgency.critical,
    _Filter.urgent => _urgency(n, now) == Urgency.urgent,
    _Filter.helpers => false,
  };

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final event = store.event;

    if (event == null) {
      return SafeArea(
        bottom: false,
        child: PageBody(
          children: [
            TopBar(title: t('No crisis yet')),
            const SizedBox(height: 20),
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

    final now = store.now();
    final open = [
      for (final n in store.eventNeeds)
        if (n.status == NeedStatus.open) n,
    ];
    int count(Urgency u) => open.where((n) => _urgency(n, now) == u).length;
    final filters = [
      (_Filter.all, t('All'), open.length),
      (_Filter.critical, t('Critical'), count(Urgency.critical)),
      (_Filter.urgent, t('Urgent'), count(Urgency.urgent)),
      (_Filter.helpers, t('Helpers'), store.activeOffers.length),
    ];

    if (lowPower.value) {
      // Low power: no map, so no tiles to draw or download. The list only.
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
          children: [
            TopBar(title: t('Help')),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.battery_saver_outlined, size: 16, color: K.outline),
                const SizedBox(width: 6),
                Flexible(child: Text(t('Low power: map off'), style: metaStyle())),
              ],
            ),
            const SizedBox(height: 12),
            SegmentPill<_Filter>(value: _filter, onChanged: (v) => setState(() => _filter = v), items: filters),
            const SizedBox(height: 18),
            ..._sheetItems(context, open.length),
          ],
        ),
      );
    }

    final height = MediaQuery.sizeOf(context).height;
    final top = MediaQuery.paddingOf(context).top;
    final tt = Theme.of(context).textTheme;
    final strip = _filter == _Filter.helpers ? const <Need>[] : stripNeeds(mine: store.myActiveNeeds, sorted: store.sortedNeeds, shows: (n) => _shows(n, now));
    // Keep pins clear of the chips on top, the buttons on the end side, and
    // the sheet and card row below.
    final mapPadding = EdgeInsetsDirectional.fromSTEB(40, top + 190, 76, height * _sheetStart + (strip.isEmpty ? 16 : 200)).resolve(Directionality.of(context));

    return Stack(
      fit: StackFit.expand,
      children: [
        _BoardMap(
          controller: _map,
          showNeeds: _filter != _Filter.helpers,
          showHelpers: _filter == _Filter.all || _filter == _Filter.helpers,
          shows: (n) => _shows(n, now),
          padding: mapPadding,
        ),
        // A soft white wash over the top of the map, as in the template, so
        // the title reads over the streets.
        IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: top + 230,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xF5FFFFFF), Color(0xC0FFFFFF), Color(0x00FFFFFF)],
                  stops: [0, 0.6, 1],
                ),
              ),
            ),
          ),
        ),
        // The crisis as the map's title, its tags and the filters on the
        // start side; round map buttons on the end side.
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  button: true,
                  label: '${t('Switch crisis')}: ${event.name}',
                  child: ExcludeSemantics(
                    child: GestureDetector(
                      onTap: () => showEventSheet(context),
                      child: Text(
                        event.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                InfoTags(event: event, now: now, online: store.online, floating: true),
                const SizedBox(height: 12),
                SegmentPill<_Filter>(floating: true, value: _filter, onChanged: (v) => setState(() => _filter = v), items: filters),
                const SizedBox(height: 14),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Column(
                    children: [
                      RoundIconButton(
                        icon: Icons.near_me_outlined,
                        label: t('Go to my place'),
                        floating: true,
                        onTap: () => _map.move(LatLng(store.originLat, store.originLng), 15),
                      ),
                      const SizedBox(height: 10),
                      RoundIconButton(
                        icon: Icons.zoom_out_map_rounded,
                        label: t('Show all'),
                        floating: true,
                        onTap: () {
                          final pts = [for (final n in store.sortedNeeds.where((n) => n.status.isActive)) LatLng(n.lat, n.lng)];
                          if (pts.length > 1) {
                            _map.fitCamera(CameraFit.coordinates(coordinates: pts, padding: mapPadding));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // The card row rides just above the sheet and fades out as the sheet
        // is pulled up past its start height.
        AnimatedBuilder(
          animation: _sheet,
          builder: (context, _) {
            final size = _sheet.isAttached ? _sheet.size : _sheetStart;
            final fade = 1 - ((size - _sheetStart) / 0.08).clamp(0.0, 1.0);
            return Positioned(
              left: 0,
              right: 0,
              bottom: size * height,
              child: IgnorePointer(
                ignoring: fade < 0.5,
                child: Opacity(
                  opacity: fade,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // A small grey label over the cards, as in the template.
                      if (strip.isNotEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 20, bottom: 4),
                          child: Text(
                            t('Requests'),
                            style: metaStyle(color: K.onSurfaceVariant, size: 13).copyWith(
                              shadows: const [
                                Shadow(color: Colors.white, blurRadius: 6),
                                Shadow(color: Colors.white, blurRadius: 12),
                              ],
                            ),
                          ),
                        ),
                      NeedStrip(
                        needs: strip,
                        card: (n) =>
                            MiniNeedCard(need: n, distance: distanceLabel(store.kmTo(n.lat, n.lng)), now: now, onTap: () => showNeedCard(context, n.id)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        DraggableScrollableSheet(
          controller: _sheet,
          initialChildSize: _sheetStart,
          minChildSize: 0.18,
          maxChildSize: 0.94,
          snap: true,
          snapSizes: const [_sheetStart],
          builder: (context, scroll) => DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [BoxShadow(color: Color(0x1A141416), blurRadius: 24, offset: Offset(0, -4))],
            ),
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 8),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: K.surfaceHighest, borderRadius: BorderRadius.circular(9)),
                  ),
                ),
                ..._sheetItems(context, open.length),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _sheetItems(BuildContext context, int openCount) {
    final store = StoreScope.of(context);
    final needHelp = store.me?.role == Role.needHelp;
    final tt = Theme.of(context).textTheme;
    return [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 14),
        child: needHelp
            ? Text(t('What do you need?'), style: tt.headlineMedium)
            : Row(
                children: [
                  Flexible(child: Text(t('Who needs help?'), style: tt.headlineMedium)),
                  const SizedBox(width: 8),
                  Text('$openCount', style: tt.headlineMedium?.copyWith(color: K.outline)),
                ],
              ),
      ),
      if (needHelp) const _AskHero() else const _HelperHero(),
      const SizedBox(height: 16),
      // Real counts, as in the template's profile stats; a tap jumps to the
      // list each one counts.
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: StatChip(
              icon: Icons.front_hand_outlined,
              value: '$openCount',
              label: t('open requests'),
              color: K.amber,
              onTap: () => setState(() => _filter = _Filter.all),
            ),
          ),
          Expanded(
            child: StatChip(
              icon: Icons.sos_outlined,
              value: '${store.eventNeeds.where((n) => n.status == NeedStatus.open && _urgency(n, store.now()) == Urgency.critical).length}',
              label: t('critical'),
              color: K.red,
              onTap: () => setState(() => _filter = _Filter.critical),
            ),
          ),
          Expanded(
            child: StatChip(
              icon: Icons.volunteer_activism_outlined,
              value: '${freeHelpers(store.activeOffers, store.busyCounts)}',
              label: t('helpers free'),
              color: K.green,
              onTap: () => setState(() => _filter = _Filter.helpers),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      const _BoardQr(),
      ...(_filter == _Filter.helpers ? _helpers(context) : _needs(context)),
    ];
  }

  List<Widget> _needs(BuildContext context) {
    final store = StoreScope.of(context);
    final now = store.now();
    final all = store.sortedNeeds.where((n) => _shows(n, now)).toList();
    final filtered = _filter != _Filter.all;
    final mine = filtered ? const <Need>[] : store.myActiveNeeds;
    final matches = filtered ? const <Need>[] : store.matchesForMe.take(3).toList();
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
      return [EmptyNote(icon: Icons.inbox_outlined, title: t('No requests yet'), body: t('Post one, or scan a code from another phone.'))];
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
    if (list.isEmpty) return [EmptyNote(icon: Icons.groups_outlined, title: t('No helpers yet'), body: t('Tap Offer help to add yourself.'))];
    return [
      KSection(
        t('Nearest first'),
        children: [for (final o in list) OfferCard(offer: o, busy: busy[o.userId] ?? 0)],
      ),
    ];
  }
}

/// Scan another phone's board, or show this one's, so requests and helpers
/// reach each other with no signal.
class _BoardQr extends StatelessWidget {
  const _BoardQr();

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final b = s.boardToShare;
    final empty = b.needs.isEmpty && b.offers.isEmpty;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(onPressed: () => openScan(context), icon: const Icon(Icons.qr_code_scanner_rounded), label: Text(t('Scan'))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: empty
                ? null
                : () => showQr(
                    context,
                    frames: s.boardFrames(),
                    title: [
                      if (b.needs.isNotEmpty) t('{n} requests', {'n': b.needs.length}),
                      if (b.offers.isNotEmpty) t('{n} helpers', {'n': b.offers.length}),
                    ].join(' · '),
                    warning: t('Has names, phone numbers and places. Show it only to people who are helping.'),
                  ),
            icon: const Icon(Icons.qr_code_2_rounded),
            label: Text(t('Share by QR')),
          ),
        ),
      ],
    );
  }
}

/// For people in need: a big red-tinted "Post a need" and quick category buttons.
class _AskHero extends StatelessWidget {
  const _AskHero();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final cats = NeedCategory.orderedFor(store.event?.type).where((c) => c != NeedCategory.other).take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: K.red),
          onPressed: () => showNeedSheet(context),
          child: ButtonLabel(Icons.front_hand_rounded, t('Post a need'), color: K.red),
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
    if (o == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(onPressed: edit, child: ButtonLabel(Icons.volunteer_activism_rounded, t('Offer help'))),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(onPressed: () => showNeedSheet(context), child: Text(t('I need help'))),
              const _TakeACall(),
            ],
          ),
        ],
      );
    }
    final card = KCard(
      color: K.tintGreen,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Avatar(icon: Icons.check_rounded, color: K.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('You are helping'), style: tt.titleMedium),
                Text(listText(o.capabilities.map((c) => t(c.label))), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
                const SizedBox(height: 4),
                MetaLine([
                  t('until {time}', {'time': TimeOfDay.fromDateTime(o.availableUntil).format(context)}),
                ]),
              ],
            ),
          ),
          FilledButton(
            onPressed: edit,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 42), backgroundColor: Colors.white, foregroundColor: K.onSurface),
            child: Text(t('Edit')),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        const SizedBox(height: 4),
        const Center(child: _TakeACall()),
      ],
    );
  }
}

/// For a volunteer answering calls: opens "Take a call".
class _TakeACall extends StatelessWidget {
  const _TakeACall();

  @override
  Widget build(BuildContext context) {
    // Depends on the locale, so a const link still changes language.
    Localizations.localeOf(context);
    return TextButton.icon(onPressed: () => CallPage.open(context), icon: const Icon(Icons.phone_in_talk_rounded, size: 18), label: Text(t('Take a call')));
  }
}

class _BoardMap extends StatelessWidget {
  final MapController controller;
  final bool showNeeds;
  final bool showHelpers;
  final bool Function(Need) shows;
  final EdgeInsets padding;
  const _BoardMap({required this.controller, required this.showNeeds, required this.showHelpers, required this.shows, required this.padding});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final now = store.now();
    final e = store.event!;
    final needs = showNeeds ? store.sortedNeeds.where((n) => n.status.isActive && shows(n)).toList() : <Need>[];
    final helpers = showHelpers ? store.activeOffers : const <Offer>[];
    // The most urgent open need gets a label, like the reference's callouts.
    final labelled = needs.where((n) => n.status == NeedStatus.open).take(1).map((n) => n.id).toSet();
    // The nearest free helper gets a "nearby" tag.
    final nearest = helpers.isEmpty ? null : helpers.first;
    final all = store.sortedNeeds.where((n) => n.status.isActive).toList();
    final points = [for (final n in all) LatLng(n.lat, n.lng), for (final o in store.activeOffers) LatLng(o.lat, o.lng)];

    Marker needMarker(Need n) {
      final (lat, lng) = store.canSeeExact(n) ? (n.lat, n.lng) : roundForPublic(n.lat, n.lng);
      final color = needColor(n, now);
      final pin = Pin(color: color, icon: n.category.icon, ring: true);
      final tap = Semantics(
        button: true,
        label: needTitle(n),
        child: GestureDetector(
          onTap: () => showNeedCard(context, n.id),
          // A plain pin looks 34 dp but takes taps across 48 dp. The label's
          // marker is wide, so only the label and pin themselves take taps.
          behavior: labelled.contains(n.id) ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
          child: labelled.contains(n.id)
              ? _Callout(
                  point: LatLng(lat, lng),
                  title: needTitle(n),
                  sub: n.note.isNotEmpty ? n.note : agoText(n.createdAt, now),
                  pin: SizedBox.square(dimension: 34, child: pin),
                )
              : Center(child: SizedBox.square(dimension: 34, child: pin)),
        ),
      );
      return labelled.contains(n.id)
          ? Marker(point: LatLng(lat, lng), width: 2 * _Callout.room, height: 104, alignment: const Alignment(0, -0.68), child: tap)
          : Marker(point: LatLng(lat, lng), width: 48, height: 48, child: tap);
    }

    return BaseMap(
      key: ValueKey(e.id),
      controller: controller,
      center: LatLng(e.lat, e.lng),
      zoom: 14,
      fitTo: points,
      fitPadding: padding,
      creditGap: padding.bottom,
      layers: [
        MarkerLayer(
          markers: [
            for (final o in helpers)
              if (o == nearest)
                Marker(
                  point: LatLng(o.lat, o.lng),
                  width: 180,
                  height: 66,
                  alignment: const Alignment(0, -0.55),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: K.blue, borderRadius: BorderRadius.circular(99), boxShadow: K.shadow),
                        child: Text(
                          t('{name} nearby', {'name': o.name}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: metaStyle(color: Colors.white, size: 12.5),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox.square(
                        dimension: 30,
                        child: Pin(color: K.green, outlined: true, icon: o.capabilities.isEmpty ? Icons.person_rounded : o.capabilities.first.icon),
                      ),
                    ],
                  ),
                )
              else
                Marker(
                  point: LatLng(o.lat, o.lng),
                  width: 28,
                  height: 28,
                  child: Pin(color: K.green, outlined: true, icon: o.capabilities.isEmpty ? Icons.person_rounded : o.capabilities.first.icon),
                ),
            // Most urgent drawn last, so it sits on top.
            for (final n in needs.reversed) needMarker(n),
            if (store.hasGps) Marker(point: LatLng(store.originLat, store.originLng), width: 18, height: 18, child: meDot),
          ],
        ),
      ],
    );
  }
}

/// A white label over a pin, with a short title and one line under it.
/// How far to slide a label [width] wide so it stays on screen when its pin,
/// at [pinX], is near an edge. The pin itself never moves.
double labelSlide(double pinX, double screenWidth, double width) {
  final half = width / 2 + 8;
  if (screenWidth < 2 * half) return 0;
  return pinX < half ? half - pinX : (pinX > screenWidth - half ? screenWidth - half - pinX : 0);
}

class _Callout extends StatelessWidget {
  final LatLng point;
  final String title;
  final String sub;
  final Widget pin;
  const _Callout({required this.point, required this.title, required this.sub, required this.pin});

  /// The label is at most [width] wide; the marker is [room] each side of
  /// the pin, so a label slid sideways still takes taps.
  static const width = 220.0;
  static const room = 240.0;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final pinX = camera.projectAtZoom(point).dx - camera.pixelOrigin.dx;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Transform.translate(
          offset: Offset(labelSlide(pinX, camera.size.width, width), 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: width),
            child: DecoratedBox(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: K.shadow),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 7, 14, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: K.font, fontSize: 13.5, fontWeight: FontWeight.w500, color: K.onSurface),
                    ),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(size: 12)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        pin,
      ],
    );
  }
}
