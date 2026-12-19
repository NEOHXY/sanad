import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';

import '../ai/call_reader.dart';
import '../ai/gemini.dart';
import '../ai/need_reader.dart';
import '../domain/bulletins.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import '../domain/supplies.dart';
import '../domain/triage.dart';
import '../l10n/strings.dart';
import '../ui/kit.dart' show lowPower;
import 'db.dart';
import 'demo_bulletins.dart';
import 'demo_supplies.dart';
import 'seed.dart';

const _uuid = Uuid();

/// App state. Reads everything from the local database at start, keeps it in
/// memory, and writes every change back (with an audit entry).
class AppStore extends ChangeNotifier {
  AppStore(this._db);
  final Db _db;

  Profile? me;

  /// Medical info for the SOS page; stays on this phone.
  MedicalInfo medical = MedicalInfo.empty;
  final Map<String, CrisisEvent> events = {};
  final Map<String, Need> needs = {};
  final Map<String, Offer> offers = {};
  final Map<String, Bulletin> bulletins = {};
  final Map<String, Centre> centres = {};
  final Map<String, StockMove> moves = {};
  final Map<String, Donation> donations = {};

  /// Emergency calls started from Sanad, for History.
  final Map<String, CallLog> calls = {};

  /// Keys this phone can sign bulletins with, one per crisis at most.
  final List<SignKey> keys = [];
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
    final med = await _db.getKv('medical');
    if (med != null) medical = MedicalInfo.fromJson((jsonDecode(med) as Map).cast<String, Object?>());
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
    for (final j in await _db.all('bulletin')) {
      final b = Bulletin.fromJson(j);
      bulletins[b.id] = b;
    }
    for (final j in await _db.all('centre')) {
      final c = Centre.fromJson(j);
      centres[c.id] = c;
    }
    for (final j in await _db.all('stock')) {
      final m = StockMove.fromJson(j);
      moves[m.id] = m;
    }
    for (final j in await _db.all('donation')) {
      final d = Donation.fromJson(j);
      donations[d.id] = d;
    }
    for (final j in await _db.all('call')) {
      final c = CallLog.fromJson(j);
      calls[c.id] = c;
    }
    final k = await _db.getKv('keys');
    if (k != null) keys.addAll([for (final x in jsonDecode(k) as List) SignKey.fromJson((x as Map).cast<String, Object?>())]);
    final seen = await _db.getKv('updatesSeen');
    updatesSeenAt = seen == null ? null : DateTime.fromMillisecondsSinceEpoch(int.parse(seen));
    final l = await _db.getKv('lang');
    lang = Lang.values.firstWhere((x) => x.name == l, orElse: () => Lang.en);
    lowPower.value = await _db.getKv('lowPower') == '1';
    aiOn = await _db.getKv('aiOn') == '1';
    _myKey = await _db.getKv('aiKey') ?? '';
    eventId = await _db.getKv('eventId');
    if (eventId == null || !events.containsKey(eventId)) {
      eventId = events.isEmpty ? null : sortedEvents.first.id;
    }
    _checkAll(bulletins.values);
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

  Future<void> saveMedical(MedicalInfo m) async {
    medical = m;
    await _db.setKv('medical', jsonEncode(m.toJson()));
    notifyListeners();
  }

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

  // ------------------------------------------------------------ AI

  /// Gemini is off until the person turns it on. With it off, nothing leaves
  /// the phone and the rules still read typed requests.
  bool aiOn = false;

  /// A key pasted on this phone. It stays in the local database only.
  String _myKey = '';
  bool get hasMyKey => _myKey.isNotEmpty;
  bool get hasBuildKey => geminiBuildKey.isNotEmpty;
  String get _aiKey => hasMyKey ? _myKey : geminiBuildKey;

  /// Why Gemini can't be asked now (English, for t()), or null when it can.
  String? get noAiReason {
    if (!aiOn) return 'AI is off';
    if (_aiKey.isEmpty) return 'No key';
    if (online == false) return 'No signal';
    return null;
  }

  Gemini? get _gemini => noAiReason == null ? Gemini(_aiKey) : null;

  Future<void> setAiOn(bool on) async {
    aiOn = on;
    await _db.setKv('aiOn', on ? '1' : '0');
    notifyListeners();
  }

  Future<void> setAiKey(String key) async {
    _myKey = key.trim();
    await _db.setKv('aiKey', _myKey);
    summary = null;
    notifyListeners();
  }

  /// Reads a typed request: the rules first, then Gemini when it is on.
  Future<ReadResult> readNeedText(String text) {
    final g = _gemini;
    return readNeed(text, ai: g == null ? null : GeminiParser(g), noAi: noAiReason);
  }

  /// Reads a volunteer's notes of a phone call: the rules first, then Gemini
  /// when it is on. The notes are not saved.
  Future<CallRead> readCallText(String text) {
    final g = _gemini;
    return readCall(text, ai: g == null ? null : GeminiCallParser(g), noAi: noAiReason);
  }

  /// The last summary of verified updates, kept until the app closes.
  UpdateSummary? summary;
  bool summing = false;
  String? summaryError;

  /// Sums up the verified, unexpired updates of this crisis with Gemini.
  Future<void> sumUpUpdates() async {
    final g = _gemini;
    final list = shareableBulletins;
    if (g == null || list.isEmpty || summing) return;
    summing = true;
    summaryError = null;
    notifyListeners();
    try {
      final lines = await sumUp(g, list, lang, now());
      summary = UpdateSummary(lines, {for (final b in list) b.id}, eventId, lang);
      if (lines.isEmpty) summaryError = 'Unclear answer';
    } on GeminiError catch (e) {
      summaryError = e.short;
    } catch (_) {
      summaryError = 'No answer, try again';
    } finally {
      summing = false;
      notifyListeners();
    }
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
      final r = await InternetAddress.lookup('a.tile.openstreetmap.fr').timeout(const Duration(seconds: 4));
      on = r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      on = false;
    }
    if (on != online) {
      online = on;
      notifyListeners();
    }
  }

  /// Android's location prompt shows on the first start only. After a "Don't
  /// allow", Sanad asks again only when the person opens something that needs
  /// a place: a need or offer form, the map pin, SOS or "I'm safe".
  Future<void> locateAtStart() async {
    final asked = await _db.getKv('askedLocation') == '1';
    if (!asked) await _db.setKv('askedLocation', '1');
    await locate(ask: !asked);
  }

  /// Finds this phone and remembers it for distances. With [ask] false it
  /// uses a permission already given and never shows Android's prompt.
  Future<bool> locate({bool ask = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && ask) perm = await Geolocator.requestPermission();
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

  /// Notes an emergency call started from Sanad, with where the phone was.
  Future<void> logCall(EmergencyService service) async {
    final c = CallLog(id: _uuid.v4(), service: service, at: now(), lat: _gpsLat, lng: _gpsLng);
    calls[c.id] = c;
    notifyListeners();
    await _db.put('call', c.id, c.toJson(), version: 1, updatedAt: c.at, actorId: me?.id ?? '');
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

  /// Makes a crisis and its crisis key. This phone keeps the private half and
  /// becomes the crisis's event admin.
  Future<CrisisEvent> addEvent({required String name, required CrisisType type, required String area, required double lat, required double lng}) async {
    final seed = newSeed();
    final id = _uuid.v4();
    final e = CrisisEvent(id: id, name: name.trim(), type: type, area: area.trim(), lat: lat, lng: lng, startedAt: now(), rootKey: await publicKeyOf(seed));
    events[e.id] = e;
    await addKey(SignKey(eventId: id, seed: b64(seed)));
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
    Set<DangerSign> signs = const {},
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
      signs: signs,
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
  /// Undo for "I'll go": gives the need back if it is still yours.
  Future<void> giveBack(Need n) async {
    final current = needs[n.id];
    if (current != null && current.status.isActive && current.claimedById == me?.id) await moveNeed(current, NeedStatus.open);
  }

  /// [etaMinutes] is how long the helper expects to take, for "On the way";
  /// any other move clears it.
  Future<bool> moveNeed(Need n, NeedStatus to, {int? etaMinutes}) async {
    final current = needs[n.id] ?? n;
    if (!canMove(current.status, to)) return false;
    final t = now();
    final eta = to == NeedStatus.onTheWay && etaMinutes != null && etaMinutes > 0 ? t.add(Duration(minutes: etaMinutes)) : null;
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
      etaAt: () => eta,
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
      diff: {'status': to.name, 'from': current.status.name, 'etaMinutes': ?etaMinutes},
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

  // ------------------------------------------------------------ sharing the board

  /// What the Help board shares by QR: open and active requests and the
  /// helpers still free to help, plus anything closed or stopped in the
  /// last day, so the other phone learns it is over.
  ({List<Need> needs, List<Offer> offers}) get boardToShare {
    final t = now();
    bool recent(DateTime at) => t.difference(at) < const Duration(days: 1);
    return (
      needs: [
        for (final n in sortedNeeds)
          if (n.status.isActive || recent(n.updatedAt)) n,
      ],
      offers: [
        for (final o in eventOffers)
          if (o.isAvailable(t) || recent(o.updatedAt)) o,
      ],
    );
  }

  List<String> boardFrames() {
    final b = boardToShare;
    return packBoard(event, b.needs, b.offers);
  }

  // ------------------------------------------------------------ bulletins

  final Map<String, Trust> _trust = {};

  /// The checked chain of a bulletin; null while it is still being checked.
  Trust? trustOf(Bulletin b) => _trust[b.id];

  Future<void> _checkAll(Iterable<Bulletin> list) async {
    final t = now();
    for (final b in list.toList()) {
      _trust[b.id] = await verifyBulletin(b, events[b.eventId]?.rootKey, t);
    }
    notifyListeners();
  }

  /// Verified first, then unverified, then expired; newest first in each.
  List<Bulletin> get eventBulletins {
    final t = now();
    int rank(Bulletin b) => b.isExpired(t) ? 2 : ((_trust[b.id]?.ok ?? true) ? 0 : 1);
    final l = bulletins.values.where((b) => b.eventId == eventId).toList();
    l.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : b.createdAt.compareTo(a.createdAt);
    });
    return l;
  }

  /// Only verified bulletins that have not expired are passed on.
  bool canShare(Bulletin b) => (trustOf(b)?.ok ?? false) && !b.isExpired(now());

  List<Bulletin> get shareableBulletins => eventBulletins.where(canShare).toList();

  /// QR codes for [list]; each code holds the crisis as well.
  List<String> framesFor(List<Bulletin> list) => packFrames(event, list);

  DateTime? updatesSeenAt;

  /// Verified updates that came from someone else since the Updates tab was
  /// last opened: the red dot on the tab.
  int get newUpdates {
    final t = now();
    return bulletins.values
        .where((b) => b.via != 'me' && (updatesSeenAt == null || b.receivedAt.isAfter(updatesSeenAt!)) && !b.isExpired(t) && (trustOf(b)?.ok ?? false))
        .length;
  }

  Future<void> markUpdatesSeen() async {
    if (newUpdates == 0) return;
    updatesSeenAt = now();
    await _db.setKv('updatesSeen', '${updatesSeenAt!.millisecondsSinceEpoch}');
    notifyListeners();
  }

  /// My key for the current crisis, if I can sign there.
  SignKey? get myKey {
    for (final k in keys) {
      if (k.eventId == eventId) return k;
    }
    return null;
  }

  Future<void> addKey(SignKey k) async {
    keys
      ..removeWhere((x) => x.eventId == k.eventId)
      ..add(k);
    await _db.setKv('keys', jsonEncode([for (final x in keys) x.toJson()]));
    notifyListeners();
  }

  Future<void> removeKey(String eventId) async {
    keys.removeWhere((x) => x.eventId == eventId);
    await _db.setKv('keys', jsonEncode([for (final x in keys) x.toJson()]));
    notifyListeners();
  }

  Future<Bulletin> postBulletin({
    required BulletinCategory category,
    required String title,
    required String body,
    required String area,
    required Duration expiresIn,
  }) async {
    final t = now();
    final b = await signBulletin(
      key: myKey!,
      id: _uuid.v4(),
      category: category,
      title: title.trim(),
      body: body.trim(),
      area: area.trim(),
      createdAt: t,
      expiresAt: t.add(expiresIn),
    );
    bulletins[b.id] = b;
    await _db.put('bulletin', b.id, b.toJson(), version: 1, updatedAt: t, actorId: me!.id);
    await _checkAll([b]);
    return b;
  }

  /// The event admin makes a key for a coordinator and returns it as a QR
  /// code. The coordinator scans it once; after that they can sign.
  Future<String> issueCoordinatorKey({required String name, required String org, required Duration validFor}) async {
    final admin = myKey!;
    final seed = newSeed();
    final t = now();
    final cert = await issueCert(
      rootSeed: unb64(admin.seed),
      eventId: admin.eventId,
      name: name.trim(),
      org: org.trim(),
      publicKey: await publicKeyOf(seed),
      issuedAt: t,
      expiresAt: t.add(validFor),
    );
    await _db.put('cert', '${cert.eventId}/${cert.publicKey}', cert.toJson(), version: 1, updatedAt: t, actorId: me!.id);
    return encodeBundle(
      Bundle(
        events: [?event],
        key: SignKey(eventId: admin.eventId, seed: b64(seed), cert: cert),
      ),
    );
  }

  /// Adds what a scanned code holds. Crises this phone already has keep
  /// their own key, so a code can never swap the key of a known crisis.
  /// A coordinator key is returned, not saved: the person confirms first.
  Future<ImportResult> importBundle(Bundle bundle) async {
    final t = now();
    final newEvents = <CrisisEvent>[];
    for (final e in bundle.events) {
      if (events.containsKey(e.id)) continue;
      events[e.id] = e;
      newEvents.add(e);
      await _db.put('event', e.id, e.toJson(), version: 1, updatedAt: t, actorId: me!.id, diff: {'via': 'qr'});
    }
    final added = <Bulletin>[];
    for (final b in bundle.bulletins) {
      if (bulletins.containsKey(b.id)) continue;
      bulletins[b.id] = b;
      added.add(b);
      await _db.put('bulletin', b.id, b.toJson(), version: 1, updatedAt: t, actorId: me!.id, diff: {'via': 'qr'});
    }
    await _checkAll(added);
    for (final c in bundle.centres) {
      final old = centres[c.id];
      if (old != null && old.version >= c.version) continue;
      centres[c.id] = c;
      await _db.put('centre', c.id, c.toJson(), version: c.version, updatedAt: t, actorId: me!.id, diff: {'via': 'qr'});
    }
    final pledges = <Donation>[];
    for (final d in bundle.donations) {
      final old = donations[d.id];
      pledges.add(old ?? d);
      if (old != null && old.version >= d.version) continue;
      donations[d.id] = d;
      pledges.last = d;
      await _db.put('donation', d.id, d.toJson(), version: d.version, updatedAt: t, actorId: me!.id, diff: {'via': 'qr'});
    }
    // Requests and offers from another phone: new ones are added, and a
    // known one is replaced only by a copy that takes over (see takesOver).
    final board = <String>{};
    final gotNeeds = <Need>[];
    for (final n in bundle.needs) {
      if (!events.containsKey(n.eventId)) continue;
      final old = needs[n.id];
      if (old != null && !takesOver(version: n.version, updatedAt: n.updatedAt, oldVersion: old.version, oldUpdatedAt: old.updatedAt)) continue;
      needs[n.id] = n;
      gotNeeds.add(n);
      board.add(n.eventId);
      await _db.put('need', n.id, n.toJson(), version: n.version, updatedAt: t, actorId: me!.id, diff: {'via': 'qr', 'version': n.version});
    }
    final gotOffers = <Offer>[];
    for (final o in bundle.offers) {
      if (!events.containsKey(o.eventId)) continue;
      final old = offers[o.id];
      if (old != null && !takesOver(version: o.version, updatedAt: o.updatedAt, oldVersion: old.version, oldUpdatedAt: old.updatedAt)) continue;
      offers[o.id] = o;
      gotOffers.add(o);
      board.add(o.eventId);
      await _db.put('offer', o.id, o.toJson(), version: o.version, updatedAt: t, actorId: me!.id, diff: {'via': 'qr', 'version': o.version});
    }
    if (eventId == null && events.isNotEmpty) {
      await selectEvent(newEvents.isNotEmpty ? newEvents.first.id : sortedEvents.first.id);
    }
    // Show the crisis the new requests belong to.
    if (board.length == 1 && board.first != eventId) await selectEvent(board.first);
    notifyListeners();
    return ImportResult(
      events: newEvents,
      bulletins: added,
      verified: added.where((b) => _trust[b.id]?.ok ?? false).length,
      key: bundle.key,
      donations: pledges,
      needs: gotNeeds,
      offers: gotOffers,
    );
  }

  /// For the demo flood only: sign as its fictional village head.
  Future<void> useDemoKey() async => addKey(await demoCoordinatorKey(now()));

  // ------------------------------------------------------------ supplies

  /// Centres, stock and open donations of the current crisis, worked out.
  Ledger get ledger => Ledger.from(
    centres.values.where((c) => c.eventId == eventId),
    moves.values.where((m) => m.eventId == eventId),
    donations.values.where((d) => d.eventId == eventId),
  );

  /// Open ones first, then newest first.
  List<Donation> get eventDonations => donations.values.where((d) => d.eventId == eventId).toList()
    ..sort((a, b) {
      final o = (a.status.isOpen ? 0 : 1).compareTo(b.status.isOpen ? 0 : 1);
      return o != 0 ? o : b.updatedAt.compareTo(a.updatedAt);
    });

  /// A centre's stock changes, newest first: the audit trail.
  List<StockMove> movesOf(String centreId) => moves.values.where((m) => m.centreId == centreId).toList()..sort((a, b) => b.at.compareTo(a.at));

  /// An open donation with this receipt code, in any crisis.
  Donation? donationByCode(String code) {
    final c = normaliseCode(code);
    if (c.length != 6) return null;
    for (final d in donations.values) {
      if (d.code == c && d.status.isOpen) return d;
    }
    return null;
  }

  Future<Centre> addCentre({required String name, required CentreKind kind, required double lat, required double lng, required String contact}) async {
    final t = now();
    final c = Centre(id: _uuid.v4(), eventId: eventId!, name: name.trim(), kind: kind, lat: lat, lng: lng, contact: contact.trim(), updatedAt: t);
    centres[c.id] = c;
    notifyListeners();
    await _db.put('centre', c.id, c.toJson(), version: 1, updatedAt: t, actorId: me!.id);
    return c;
  }

  /// Sets how much of an item a centre wants to hold. 0 stops tracking it.
  Future<void> setNeeded(Centre c, SupplyItem item, int qty) async {
    final current = centres[c.id] ?? c;
    final t = now();
    final needed = {...current.needed}..remove(item);
    if (qty > 0) needed[item] = qty;
    final updated = current.copyWith(needed: needed, updatedAt: t, version: current.version + 1);
    centres[c.id] = updated;
    notifyListeners();
    await _db.put('centre', c.id, updated.toJson(), version: updated.version, updatedAt: t, actorId: me!.id, diff: {'needed': item.name, 'qty': qty});
  }

  Future<void> _addMove(String centreId, String eventId, SupplyItem item, int delta, MoveReason reason, {String? donationId}) async {
    if (delta == 0) return;
    final t = now();
    final m = StockMove(
      id: _uuid.v4(),
      eventId: eventId,
      centreId: centreId,
      item: item,
      delta: delta,
      reason: reason,
      byId: me!.id,
      byName: me!.name,
      at: t,
      donationId: donationId,
    );
    moves[m.id] = m;
    await _db.put('stock', m.id, m.toJson(), version: 1, updatedAt: t, actorId: me!.id);
  }

  /// A fresh count: stored as the difference from what the ledger says.
  Future<void> countStock(Centre c, SupplyItem item, int counted) async {
    await _addMove(c.id, c.eventId, item, counted - ledger.onHand(c.id, item), MoveReason.counted);
    notifyListeners();
  }

  Future<void> giveOut(Centre c, SupplyItem item, int qty) async {
    await _addMove(c.id, c.eventId, item, -qty, MoveReason.givenOut);
    notifyListeners();
  }

  Donation _newDonation({
    required String centreId,
    String? fromCentreId,
    required String donorName,
    required Map<SupplyItem, int> items,
    required DonationStatus status,
  }) {
    final t = now();
    return Donation(
      id: _uuid.v4(),
      eventId: eventId!,
      centreId: centreId,
      fromCentreId: fromCentreId,
      donorId: me!.id,
      donorName: donorName,
      items: {
        for (final e in items.entries)
          if (e.value > 0) e.key: e.value,
      },
      status: status,
      code: newDonationCode(),
      createdAt: t,
      updatedAt: t,
      version: 1,
      history: [
        DonationStep(status: DonationStatus.pledged, byName: me!.name, at: t),
        if (status == DonationStatus.inTransit) DonationStep(status: DonationStatus.inTransit, byName: me!.name, at: t),
      ],
    );
  }

  /// A pledge of goods to a centre.
  Future<Donation> pledge({required String centreId, required Map<SupplyItem, int> items}) async {
    final d = _newDonation(centreId: centreId, donorName: me!.name, items: items, status: DonationStatus.pledged);
    donations[d.id] = d;
    notifyListeners();
    await _db.put('donation', d.id, d.toJson(), version: 1, updatedAt: d.createdAt, actorId: me!.id);
    return d;
  }

  /// Moves spare stock from one centre to another: it leaves the first
  /// centre now and is on the way until the second one receives it.
  Future<Donation> startTransfer(Transfer tr, {int? qty}) async {
    final n = qty ?? tr.qty;
    final d = _newDonation(centreId: tr.to.id, fromCentreId: tr.from.id, donorName: tr.from.name, items: {tr.item: n}, status: DonationStatus.inTransit);
    donations[d.id] = d;
    await _addMove(tr.from.id, tr.from.eventId, tr.item, -n, MoveReason.sent, donationId: d.id);
    notifyListeners();
    await _db.put('donation', d.id, d.toJson(), version: 1, updatedAt: d.createdAt, actorId: me!.id);
    return d;
  }

  Future<bool> _moveDonation(Donation d, DonationStatus to, {Map<SupplyItem, int>? received}) async {
    final current = donations[d.id] ?? d;
    if (!canMoveDonation(current.status, to)) return false;
    final t = now();
    final updated = current.copyWith(
      status: to,
      received: received,
      updatedAt: t,
      version: current.version + 1,
      history: [
        ...current.history,
        DonationStep(status: to, byName: me!.name, at: t),
      ],
    );
    donations[d.id] = updated;
    await _db.put(
      'donation',
      d.id,
      updated.toJson(),
      version: updated.version,
      updatedAt: t,
      actorId: me!.id,
      diff: {'status': to.name, 'from': current.status.name},
    );
    return true;
  }

  Future<bool> setOnTheWay(Donation d) async {
    final ok = await _moveDonation(d, DonationStatus.inTransit);
    notifyListeners();
    return ok;
  }

  /// Cancels a donation. A transfer already on its way goes back to stock
  /// at the centre it left.
  Future<bool> cancelDonation(Donation d) async {
    final current = donations[d.id] ?? d;
    final wasSent = current.isTransfer && current.status == DonationStatus.inTransit;
    final ok = await _moveDonation(current, DonationStatus.cancelled);
    if (ok && wasSent) {
      for (final e in current.items.entries) {
        await _addMove(current.fromCentreId!, current.eventId, e.key, e.value, MoveReason.returned, donationId: current.id);
      }
    }
    notifyListeners();
    return ok;
  }

  /// The centre got the goods: what arrived goes into its stock.
  Future<bool> receiveDonation(Donation d, Map<SupplyItem, int> got) async {
    final clean = {
      for (final e in got.entries)
        if (e.value > 0) e.key: e.value,
    };
    final ok = await _moveDonation(d, DonationStatus.received, received: clean);
    if (ok) {
      for (final e in clean.entries) {
        await _addMove(d.centreId, d.eventId, e.key, e.value, MoveReason.received, donationId: d.id);
      }
    }
    notifyListeners();
    return ok;
  }

  /// The QR code for a donation: it carries the crisis and the centre too,
  /// so the centre's phone can take it in with no signal.
  String donationCode(Donation d) => encodeBundle(Bundle(events: [?events[d.eventId]], centres: [?centres[d.centreId]], donations: [d]));

  // ------------------------------------------------------------ demo data

  static const _demoIds = {demoEventId, demoFireId};

  bool get hasDemo => events.keys.any(_demoIds.contains);

  /// True while the demo is being built and signed (a few seconds).
  bool demoLoading = false;

  /// Loads the two fictional demo crises: the flood and the house fire.
  Future<void> loadDemo() async {
    if (demoLoading) return;
    demoLoading = true;
    notifyListeners();
    try {
      await _loadDemo();
    } finally {
      demoLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadDemo() async {
    await removeDemo();
    final t = now();
    final roots = {demoEventId: await publicKeyOf(demoFloodRootSeed), demoFireId: await publicKeyOf(demoFireRootSeed)};
    for (final d in [buildDemo(t), buildFireDemo(t)]) {
      final e = d.event.withRootKey(roots[d.event.id]!);
      events[e.id] = e;
      for (final n in d.needs) {
        needs[n.id] = n;
      }
      for (final o in d.offers) {
        offers[o.id] = o;
      }
      await _db.putMany('event', [(e.id, 1, e.startedAt, e.toJson())]);
      await _db.putMany('need', [for (final n in d.needs) (n.id, n.version, n.updatedAt, n.toJson())]);
      await _db.putMany('offer', [for (final o in d.offers) (o.id, o.version, o.updatedAt, o.toJson())]);
    }
    final sup = buildDemoSupplies(t);
    for (final c in sup.centres) {
      centres[c.id] = c;
    }
    for (final m in sup.moves) {
      moves[m.id] = m;
    }
    for (final d in sup.donations) {
      donations[d.id] = d;
    }
    await _db.putMany('centre', [for (final c in sup.centres) (c.id, c.version, c.updatedAt, c.toJson())]);
    await _db.putMany('stock', [for (final m in sup.moves) (m.id, 1, m.at, m.toJson())]);
    await _db.putMany('donation', [for (final d in sup.donations) (d.id, d.version, d.updatedAt, d.toJson())]);
    final demoBulletins = await buildDemoBulletins(t);
    for (final b in demoBulletins) {
      bulletins[b.id] = b;
    }
    await _db.putMany('bulletin', [for (final b in demoBulletins) (b.id, 1, b.createdAt, b.toJson())]);
    // Demo updates are not "new": no red dot right after loading.
    updatesSeenAt = t;
    await _db.setKv('updatesSeen', '${t.millisecondsSinceEpoch}');
    await _checkAll(demoBulletins);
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
    final bulletinIds = [
      for (final b in bulletins.values)
        if (_demoIds.contains(b.eventId)) b.id,
    ];
    List<String> inDemo<T>(Map<String, T> m, String Function(T) ev) => [
      for (final e in m.entries)
        if (_demoIds.contains(ev(e.value))) e.key,
    ];
    final centreIds = inDemo(centres, (c) => c.eventId);
    final moveIds = inDemo(moves, (m) => m.eventId);
    final donationIds = inDemo(donations, (d) => d.eventId);
    centreIds.forEach(centres.remove);
    moveIds.forEach(moves.remove);
    donationIds.forEach(donations.remove);
    await _db.deleteMany('centre', centreIds);
    await _db.deleteMany('stock', moveIds);
    await _db.deleteMany('donation', donationIds);
    needIds.forEach(needs.remove);
    offerIds.forEach(offers.remove);
    bulletinIds.forEach(bulletins.remove);
    bulletinIds.forEach(_trust.remove);
    if (keys.any((k) => _demoIds.contains(k.eventId))) {
      keys.removeWhere((k) => _demoIds.contains(k.eventId));
      await _db.setKv('keys', jsonEncode([for (final x in keys) x.toJson()]));
    }
    _demoIds.forEach(events.remove);
    await _db.deleteMany('need', needIds);
    await _db.deleteMany('offer', offerIds);
    await _db.deleteMany('bulletin', bulletinIds);
    await _db.deleteMany('event', _demoIds.toList());
    if (_demoIds.contains(eventId)) {
      eventId = events.isEmpty ? null : sortedEvents.first.id;
      if (eventId != null) await _db.setKv('eventId', eventId!);
    }
    notifyListeners();
  }

  Future<int> changeCount() => _db.changeCount();
}

class ImportResult {
  final List<CrisisEvent> events;
  final List<Bulletin> bulletins;
  final int verified;
  final SignKey? key;

  /// Pledges in the code, as this phone now has them.
  final List<Donation> donations;

  /// Requests and offers that were new here, or newer than the copy here.
  final List<Need> needs;
  final List<Offer> offers;
  const ImportResult({
    required this.events,
    required this.bulletins,
    required this.verified,
    this.key,
    this.donations = const [],
    this.needs = const [],
    this.offers = const [],
  });

  bool get isEmpty => events.isEmpty && bulletins.isEmpty && key == null && donations.isEmpty && needs.isEmpty && offers.isEmpty;
}

/// A Gemini summary and the updates it was made from.
class UpdateSummary {
  final List<String> lines;
  final Set<String> ids;
  final String? eventId;
  final Lang language;
  const UpdateSummary(this.lines, this.ids, this.eventId, this.language);

  /// True when it still covers exactly [list], in the language in use.
  bool covers(String? event, Iterable<Bulletin> list) =>
      event == eventId && language == lang && ids.length == list.length && list.every((b) => ids.contains(b.id));
}
