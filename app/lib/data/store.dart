import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';

import '../domain/models.dart';
import '../domain/rules.dart';
import '../l10n/strings.dart';
import '../ui/kit.dart' show lowPower;
import 'db.dart';
import 'seed.dart';

const _uuid = Uuid();

/// App state. Reads everything from the local database at start, keeps it in
/// memory, and writes every change back (with an audit entry).
class AppStore extends ChangeNotifier {
  AppStore(this._db);
  final Db _db;

  Profile? me;
  final Map<String, CrisisEvent> events = {};
  final Map<String, Need> needs = {};
  final Map<String, Offer> offers = {};
  String? eventId;

  /// Where distances are measured from: the phone's GPS when it is inside the
  /// crisis area (within 100 km), else the centre of the crisis. A coordinator
  /// far away then still sees useful distances.
  double? _gpsLat, _gpsLng;
  static const _nearKm = 100.0;
  bool get hasGps {
    final e = event;
    if (_gpsLat == null) return false;
    return e == null || distanceKm(_gpsLat!, _gpsLng!, e.lat, e.lng) <= _nearKm;
  }

  static Future<AppStore> load() async {
    final s = AppStore(await Db.open());
    await s._load();
    return s;
  }

  Future<void> _load() async {
    final p = await _db.getKv('profile');
    if (p != null) me = Profile.fromJson((jsonDecode(p) as Map).cast<String, Object?>());
    for (final j in await _db.all('event')) {
      final e = CrisisEvent.fromJson(j);
      events[e.id] = e;
    }
    for (final j in await _db.all('need')) {
      final n = Need.fromJson(j);
      needs[n.id] = n;
    }
    for (final j in await _db.all('offer')) {
      final o = Offer.fromJson(j);
      offers[o.id] = o;
    }
    final l = await _db.getKv('lang');
    lang = Lang.values.firstWhere((x) => x.name == l, orElse: () => Lang.en);
    lowPower.value = await _db.getKv('lowPower') == '1';
    eventId = await _db.getKv('eventId');
    if (eventId == null || !events.containsKey(eventId)) {
      eventId = events.isEmpty ? null : sortedEvents.first.id;
    }
  }

  // ------------------------------------------------------------ reading

  DateTime now() => DateTime.now();

  CrisisEvent? get event => eventId == null ? null : events[eventId];

  List<CrisisEvent> get sortedEvents => events.values.toList()..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  double get originLat => hasGps ? _gpsLat! : event?.lat ?? 2.24;
  double get originLng => hasGps ? _gpsLng! : event?.lng ?? 102.27;

  Iterable<Need> get eventNeeds => needs.values.where((n) => n.eventId == eventId);
  Iterable<Offer> get eventOffers => offers.values.where((o) => o.eventId == eventId);

  List<Need> get sortedNeeds => sortNeeds(eventNeeds, lat: originLat, lng: originLng, now: now());

  List<Offer> get activeOffers {
    final t = now();
    return eventOffers.where((o) => o.isAvailable(t)).toList()
      ..sort((a, b) => distanceKm(originLat, originLng, a.lat, a.lng).compareTo(distanceKm(originLat, originLng, b.lat, b.lng)));
  }

  /// My current offer of help in this crisis, if any.
  Offer? get myOffer {
    final t = now();
    for (final o in eventOffers) {
      if (o.userId == me?.id && o.isAvailable(t)) return o;
    }
    return null;
  }

  /// Open needs that fit my offer.
  List<Need> get matchesForMe {
    final o = myOffer;
    return o == null ? const [] : needsForOffer(o, eventNeeds, now());
  }

  /// Needs I posted or am handling, still active.
  List<Need> get myActiveNeeds =>
      sortNeeds(eventNeeds.where((n) => n.status.isActive && (n.createdById == me?.id || n.claimedById == me?.id)), lat: originLat, lng: originLng, now: now());

  Map<String, int> get busyCounts {
    final m = <String, int>{};
    for (final n in eventNeeds) {
      if (n.status.isActive && n.claimedById != null) m[n.claimedById!] = (m[n.claimedById!] ?? 0) + 1;
    }
    return m;
  }

  List<Match> matchesFor(Need n) => matchVolunteers(n, offers.values, now(), busy: busyCounts);

  /// The poster and the volunteer who claimed the need see the exact place
  /// and phone number; everyone else sees a rounded place.
  bool canSeeExact(Need n) => n.createdById == me?.id || (n.claimedById != null && n.claimedById == me?.id);

  // ------------------------------------------------------------ profile

  Future<void> saveProfile(String name, String? phone, {Role? role}) async {
    me = Profile(
      id: me?.id ?? _uuid.v4(),
      name: name.trim(),
      phone: (phone?.trim().isEmpty ?? true) ? null : phone!.trim(),
      role: role ?? me?.role ?? Role.canHelp,
    );
    await _db.setKv('profile', jsonEncode(me!.toJson()));
    notifyListeners();
  }

  Future<void> setRole(Role r) => saveProfile(me!.name, me!.phone, role: r);

  // ------------------------------------------------------------ settings

  Future<void> setLang(Lang l) async {
    lang = l;
    await _db.setKv('lang', l.name);
    notifyListeners();
  }

  Future<void> setLowPower(bool on) async {
    lowPower.value = on;
    await _db.setKv('lowPower', on ? '1' : '0');
    notifyListeners();
  }

  // ------------------------------------------------------------ connection

  /// null until the first check. Checked with a DNS lookup of the map tile
  /// server, which the app needs anyway.
  bool? online;
  Timer? _netTimer;

  void watchConnection() {
    _netTimer ??= Timer.periodic(const Duration(seconds: 20), (_) => _checkNet());
    _checkNet();
  }

  Future<void> _checkNet() async {
    bool on;
    try {
      final r = await InternetAddress.lookup('tile.openstreetmap.org').timeout(const Duration(seconds: 4));
      on = r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      on = false;
    }
    if (on != online) {
      online = on;
      notifyListeners();
    }
  }

  /// Asks for location once and remembers it for distances.
  Future<bool> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return false;
      Position? pos;
      try {
        // Plain Android GPS, not Google's fused service: it works without
        // Play services and never shows Google's "Location Accuracy" prompt.
        pos = await Geolocator.getCurrentPosition(locationSettings: AndroidSettings(forceLocationManager: true, timeLimit: const Duration(seconds: 8)));
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition(forceAndroidLocationManager: true);
      }
      if (pos == null) return false;
      _gpsLat = pos.latitude;
      _gpsLng = pos.longitude;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The last GPS fix, wherever it is.
  (double, double)? get gps => _gpsLat == null ? null : (_gpsLat!, _gpsLng!);

  /// The phone's position for a form, when it is inside the crisis area.
  Future<(double, double)?> currentPosition() async {
    if (await locate() && hasGps) return (_gpsLat!, _gpsLng!);
    return null;
  }

  // ------------------------------------------------------------ events

  Future<void> selectEvent(String id) async {
    eventId = id;
    await _db.setKv('eventId', id);
    notifyListeners();
  }

  Future<CrisisEvent> addEvent({required String name, required CrisisType type, required String area, required double lat, required double lng}) async {
    final e = CrisisEvent(id: _uuid.v4(), name: name.trim(), type: type, area: area.trim(), lat: lat, lng: lng, startedAt: now());
    events[e.id] = e;
    await _db.put('event', e.id, e.toJson(), version: 1, updatedAt: e.startedAt, actorId: me!.id);
    await selectEvent(e.id);
    return e;
  }

  // ------------------------------------------------------------ needs

  Future<Need> postNeed({
    required NeedCategory category,
    required int people,
    required Set<NeedFlag> flags,
    required double lat,
    required double lng,
    required String note,
    String? phone,
  }) async {
    final t = now();
    final n = Need(
      id: _uuid.v4(),
      eventId: eventId!,
      category: category,
      people: people,
      flags: flags,
      lat: lat,
      lng: lng,
      note: note.trim(),
      phone: (phone?.trim().isEmpty ?? true) ? null : phone!.trim(),
      status: NeedStatus.open,
      createdById: me!.id,
      createdByName: me!.name,
      claimedById: null,
      claimedByName: null,
      createdAt: t,
      updatedAt: t,
      version: 1,
      history: [StatusStep(status: NeedStatus.open, byId: me!.id, byName: me!.name, at: t)],
    );
    needs[n.id] = n;
    notifyListeners();
    await _db.put('need', n.id, n.toJson(), version: 1, updatedAt: t, actorId: me!.id);
    return n;
  }

  List<Need> duplicatesOf({required NeedCategory category, required double lat, required double lng}) =>
      possibleDuplicates(eventId: eventId!, category: category, lat: lat, lng: lng, existing: eventNeeds, now: now());

  /// Moves a need to a new status if the move is allowed. Claiming sets me as
  /// the helper; releasing clears the helper.
  Future<bool> moveNeed(Need n, NeedStatus to) async {
    final current = needs[n.id] ?? n;
    if (!canMove(current.status, to)) return false;
    final t = now();
    final claim = to == NeedStatus.claimed;
    final release = to == NeedStatus.open;
    final updated = current.copyWith(
      status: to,
      claimedById: claim ? () => me!.id : (release ? () => null : null),
      claimedByName: claim ? () => me!.name : (release ? () => null : null),
      updatedAt: t,
      version: current.version + 1,
      history: [
        ...current.history,
        StatusStep(status: to, byId: me!.id, byName: me!.name, at: t),
      ],
    );
    needs[n.id] = updated;
    notifyListeners();
    await _db.put(
      'need',
      n.id,
      updated.toJson(),
      version: updated.version,
      updatedAt: t,
      actorId: me!.id,
      diff: {'status': to.name, 'from': current.status.name},
    );
    return true;
  }

  // ------------------------------------------------------------ offers

  Future<Offer> postOffer({
    required Set<Capability> capabilities,
    required double radiusKm,
    required Duration availableFor,
    required double lat,
    required double lng,
    required String note,
    String? phone,
  }) async {
    final t = now();
    // One active offer per person per crisis: a new one replaces the old.
    final old = myOffer;
    if (old != null) await stopOffer(old);
    final o = Offer(
      id: _uuid.v4(),
      eventId: eventId!,
      userId: me!.id,
      name: me!.name,
      capabilities: capabilities,
      radiusKm: radiusKm,
      availableUntil: t.add(availableFor),
      lat: lat,
      lng: lng,
      note: note.trim(),
      phone: (phone?.trim().isEmpty ?? true) ? null : phone!.trim(),
      createdAt: t,
      updatedAt: t,
      version: 1,
    );
    offers[o.id] = o;
    notifyListeners();
    await _db.put('offer', o.id, o.toJson(), version: 1, updatedAt: t, actorId: me!.id);
    return o;
  }

  Future<void> stopOffer(Offer o) async {
    final t = now();
    final updated = o.copyWith(availableUntil: t, updatedAt: t, version: o.version + 1);
    offers[o.id] = updated;
    notifyListeners();
    await _db.put('offer', o.id, updated.toJson(), version: updated.version, updatedAt: t, actorId: me!.id, diff: {'stopped': true});
  }

  // ------------------------------------------------------------ demo data

  static const _demoIds = {demoEventId, demoFireId};

  bool get hasDemo => events.keys.any(_demoIds.contains);

  /// Loads the two fictional demo crises: the flood and the house fire.
  Future<void> loadDemo() async {
    await removeDemo();
    final t = now();
    for (final d in [buildDemo(t), buildFireDemo(t)]) {
      events[d.event.id] = d.event;
      for (final n in d.needs) {
        needs[n.id] = n;
      }
      for (final o in d.offers) {
        offers[o.id] = o;
      }
      await _db.putMany('event', [(d.event.id, 1, d.event.startedAt, d.event.toJson())]);
      await _db.putMany('need', [for (final n in d.needs) (n.id, n.version, n.updatedAt, n.toJson())]);
      await _db.putMany('offer', [for (final o in d.offers) (o.id, o.version, o.updatedAt, o.toJson())]);
    }
    await selectEvent(demoEventId);
  }

  /// Removes the demo crises and everything in them, including anything I
  /// posted there.
  Future<void> removeDemo() async {
    final needIds = [
      for (final n in needs.values)
        if (_demoIds.contains(n.eventId)) n.id,
    ];
    final offerIds = [
      for (final o in offers.values)
        if (_demoIds.contains(o.eventId)) o.id,
    ];
    needIds.forEach(needs.remove);
    offerIds.forEach(offers.remove);
    _demoIds.forEach(events.remove);
    await _db.deleteMany('need', needIds);
    await _db.deleteMany('offer', offerIds);
    await _db.deleteMany('event', _demoIds.toList());
    if (_demoIds.contains(eventId)) {
      eventId = events.isEmpty ? null : sortedEvents.first.id;
      if (eventId != null) await _db.setKv('eventId', eventId!);
    }
    notifyListeners();
  }

  Future<int> changeCount() => _db.changeCount();
}
