import 'dart:math' as math;

import 'models.dart';

/// Rule-based logic for the Help Board. No AI and no network: every rule here
/// runs on the phone and is covered by unit tests.
///
/// The weights below are a first design guess, not research figures. TODO: tune
/// them with relief groups.

// ---------------------------------------------------------------- distance

/// Great-circle distance in kilometres (haversine).
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  final dLat = _rad(lat2 - lat1);
  final dLng = _rad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) + math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _rad(double deg) => deg * math.pi / 180;

/// Short text for a distance: "350 m", "2.4 km".
String distanceLabel(double km) {
  if (km < 1) return '${(km * 1000 / 10).round() * 10} m';
  if (km < 10) return '${km.toStringAsFixed(1)} km';
  return '${km.round()} km';
}

/// The public board shows a need's place rounded to a grid of about 200 m, so
/// a home address is not exposed. Only the poster and the volunteer who
/// claimed the need see the exact point.
const publicGridDeg = 0.002;

(double, double) roundForPublic(double lat, double lng) => ((lat / publicGridDeg).round() * publicGridDeg, (lng / publicGridDeg).round() * publicGridDeg);

// ---------------------------------------------------------------- urgency

const categoryWeight = {
  NeedCategory.rescue: 50,
  NeedCategory.search: 45,
  NeedCategory.medical: 40,
  NeedCategory.water: 25,
  NeedCategory.shelter: 25,
  NeedCategory.food: 20,
  NeedCategory.power: 20,
  NeedCategory.transport: 15,
  NeedCategory.care: 15,
  NeedCategory.cleanup: 10,
  NeedCategory.other: 10,
};

const flagWeight = {NeedFlag.elderly: 10, NeedFlag.disabled: 10, NeedFlag.pregnant: 10, NeedFlag.child: 8, NeedFlag.medical: 10};

/// Three levels, as in DESIGN.md: critical (life at risk), urgent, normal.
enum Urgency { critical, urgent, normal }

/// Category weight + risk flags + group size (+1 a person, up to +5) + time
/// waiting (+1 every 15 minutes, up to +10). A request with a danger sign
/// from a call is always critical.
int urgencyScore(Need n, DateTime now) {
  var s = categoryWeight[n.category]!;
  for (final f in n.flags) {
    s += flagWeight[f]!;
  }
  s += math.min(n.people - 1, 5);
  if (n.status.isActive) {
    final waited = now.difference(n.createdAt).inMinutes;
    if (waited > 0) s += math.min(waited ~/ 15, 10);
  }
  return n.signs.isEmpty ? s : math.max(s, criticalScore);
}

/// The lowest critical score.
const criticalScore = 60;

Urgency urgencyOf(int score) => score >= criticalScore
    ? Urgency.critical
    : score >= 30
    ? Urgency.urgent
    : Urgency.normal;

/// Open needs first, then ones being handled, then closed ones. Inside each
/// group: most urgent first, then nearest.
List<Need> sortNeeds(Iterable<Need> needs, {required double lat, required double lng, required DateTime now}) {
  int group(NeedStatus s) => switch (s) {
    NeedStatus.open => 0,
    NeedStatus.claimed || NeedStatus.onTheWay => 1,
    NeedStatus.done || NeedStatus.cancelled => 2,
  };
  final list = needs.toList();
  final score = {for (final n in list) n.id: urgencyScore(n, now)};
  final dist = {for (final n in list) n.id: distanceKm(lat, lng, n.lat, n.lng)};
  list.sort((a, b) {
    final g = group(a.status).compareTo(group(b.status));
    if (g != 0) return g;
    final u = score[b.id]!.compareTo(score[a.id]!);
    if (u != 0) return u;
    return dist[a.id]!.compareTo(dist[b.id]!);
  });
  return list;
}

// ---------------------------------------------------------------- status

/// Allowed status moves. Status only moves forward, except that a volunteer
/// can release a claim (back to open).
bool canMove(NeedStatus from, NeedStatus to) => switch (from) {
  NeedStatus.open => to == NeedStatus.claimed || to == NeedStatus.done || to == NeedStatus.cancelled,
  NeedStatus.claimed => to == NeedStatus.onTheWay || to == NeedStatus.done || to == NeedStatus.open || to == NeedStatus.cancelled,
  NeedStatus.onTheWay => to == NeedStatus.done || to == NeedStatus.open || to == NeedStatus.cancelled,
  NeedStatus.done || NeedStatus.cancelled => false,
};

// ---------------------------------------------------------------- matching

/// Which volunteer skills can meet each kind of need.
const helpsWith = {
  NeedCategory.rescue: {Capability.boat, Capability.fourByFour},
  NeedCategory.search: {Capability.hands, Capability.driver, Capability.fourByFour, Capability.boat},
  NeedCategory.medical: {Capability.medic},
  NeedCategory.water: {Capability.lorry, Capability.fourByFour, Capability.boat, Capability.driver},
  NeedCategory.food: {Capability.cook, Capability.lorry, Capability.fourByFour, Capability.driver},
  NeedCategory.shelter: {Capability.shelter},
  NeedCategory.power: {Capability.generator},
  NeedCategory.transport: {Capability.driver, Capability.fourByFour, Capability.lorry, Capability.boat},
  NeedCategory.care: {Capability.hands, Capability.cook, Capability.medic, Capability.driver},
  NeedCategory.cleanup: {Capability.hands, Capability.lorry},
  NeedCategory.other: {Capability.hands},
};

class Match {
  final Offer offer;
  final double km;
  final Set<Capability> fits;
  final double score;
  const Match(this.offer, this.km, this.fits, this.score);
}

/// The best volunteers for [need]: they must be free now, have a skill that
/// fits, and be within their own travel radius. Closer and less busy first.
/// [busy] counts the needs each user is already handling.
List<Match> matchVolunteers(Need need, Iterable<Offer> offers, DateTime now, {Map<String, int> busy = const {}, int limit = 3}) {
  final wanted = helpsWith[need.category]!;
  final out = <Match>[];
  for (final o in offers) {
    if (o.eventId != need.eventId || !o.isAvailable(now) || o.userId == need.createdById) continue;
    final fits = o.capabilities.intersection(wanted);
    if (fits.isEmpty && need.category != NeedCategory.other) continue;
    final km = distanceKm(need.lat, need.lng, o.lat, o.lng);
    if (km > o.radiusKm) continue;
    final score = 100 + fits.length * 5 - km * 5 - (busy[o.userId] ?? 0) * 20;
    out.add(Match(o, km, fits, score));
  }
  out.sort((a, b) => b.score.compareTo(a.score));
  return out.take(limit).toList();
}

/// Open needs that [offer] can help with, within its radius, most urgent first.
List<Need> needsForOffer(Offer offer, Iterable<Need> needs, DateTime now) {
  if (!offer.isAvailable(now)) return const [];
  final list = [
    for (final n in needs)
      if (n.eventId == offer.eventId &&
          n.status == NeedStatus.open &&
          n.createdById != offer.userId &&
          (helpsWith[n.category]!.intersection(offer.capabilities).isNotEmpty || n.category == NeedCategory.other) &&
          distanceKm(n.lat, n.lng, offer.lat, offer.lng) <= offer.radiusKm)
        n,
  ];
  return sortNeeds(list, lat: offer.lat, lng: offer.lng, now: now);
}

// ---------------------------------------------------------------- duplicates

const duplicateRadiusKm = 0.05;
const duplicateWindow = Duration(hours: 2);

/// Active needs of the same kind posted within about 50 m in the last 2 hours.
/// The app asks "Is this the same request?" before posting a new one.
List<Need> possibleDuplicates({
  required String eventId,
  required NeedCategory category,
  required double lat,
  required double lng,
  required Iterable<Need> existing,
  required DateTime now,
}) => [
  for (final n in existing)
    if (n.eventId == eventId &&
        n.category == category &&
        n.status.isActive &&
        now.difference(n.createdAt) <= duplicateWindow &&
        distanceKm(lat, lng, n.lat, n.lng) <= duplicateRadiusKm)
      n,
];

// ---------------------------------------------------------------- text

String peopleLabel(int n) => n == 1 ? '1 person' : '$n people';

// ---------------------------------------------------------------- time

/// "just now", "5 min ago", "2 h ago", "3 d ago".
String ago(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

/// The Help map's card row: my own active requests first, then the most
/// urgent open ones, all passing the filter, with no repeats, at most [max].
List<Need> stripNeeds({required List<Need> mine, required List<Need> sorted, required bool Function(Need) shows, int max = 5}) {
  final out = <Need>[];
  final seen = <String>{};
  for (final n in [...mine, ...sorted.where((n) => n.status == NeedStatus.open)]) {
    if (out.length >= max) break;
    if (shows(n) && seen.add(n.id)) out.add(n);
  }
  return out;
}

/// Helpers on offer who are on no request right now.
int freeHelpers(Iterable<Offer> offers, Map<String, int> busy) => offers.where((o) => (busy[o.userId] ?? 0) == 0).length;

/// For the Me page, across every crisis: requests I created (calls I logged
/// for others included), and requests I took that are now done.
({int posted, int helped}) myCounts(Iterable<Need> needs, String? meId) {
  if (meId == null) return (posted: 0, helped: 0);
  var posted = 0;
  var helped = 0;
  for (final n in needs) {
    if (n.createdById == meId) posted++;
    if (n.claimedById == meId && n.status == NeedStatus.done) helped++;
  }
  return (posted: posted, helped: helped);
}

enum HistoryKind { asked, helped, offered, called }

/// One line of my history. For a request, [id] is the need's id on both
/// phones, so its reference code is the same for the asker and the helper.
typedef HistoryItem = ({HistoryKind kind, String id, DateTime at, Need? need, Offer? offer, CallLog? call});

/// What I asked for, the requests I took, my offers and my calls, newest
/// first. Calls are only ever on this phone, so they all count.
List<HistoryItem> myHistory({required Iterable<Need> needs, required Iterable<Offer> offers, required Iterable<CallLog> calls, required String? meId}) {
  final out = <HistoryItem>[];
  if (meId != null) {
    for (final n in needs) {
      if (n.createdById == meId) out.add((kind: HistoryKind.asked, id: n.id, at: n.createdAt, need: n, offer: null, call: null));
      if (n.claimedById == meId) {
        final took = n.history.where((h) => h.status == NeedStatus.claimed && h.byId == meId).lastOrNull?.at ?? n.updatedAt;
        out.add((kind: HistoryKind.helped, id: n.id, at: took, need: n, offer: null, call: null));
      }
    }
    for (final o in offers) {
      if (o.userId == meId) out.add((kind: HistoryKind.offered, id: o.id, at: o.createdAt, need: null, offer: o, call: null));
    }
  }
  for (final c in calls) {
    out.add((kind: HistoryKind.called, id: c.id, at: c.at, need: null, offer: null, call: c));
  }
  out.sort((a, b) => b.at.compareTo(a.at));
  return out;
}

/// When the same request or offer comes from another phone, whether its copy
/// replaces the one here: the copy with more steps wins; on a tie, the one
/// changed first, so the first helper to say "I'll go" keeps it. Both phones
/// pick the same copy, whichever scans first.
bool takesOver({required int version, required DateTime updatedAt, required int oldVersion, required DateTime oldUpdatedAt}) =>
    version > oldVersion || (version == oldVersion && updatedAt.isBefore(oldUpdatedAt));

/// Minutes until the helper on the way expects to arrive: 0 once that time
/// has passed, null when no one is on the way or they gave no time.
int? etaMinutesLeft(Need n, DateTime now) {
  if (n.status != NeedStatus.onTheWay || n.etaAt == null) return null;
  final s = n.etaAt!.difference(now).inSeconds;
  return s <= 0 ? 0 : (s / 60).ceil();
}
