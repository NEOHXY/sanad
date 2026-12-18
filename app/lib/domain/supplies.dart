import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'rules.dart' show distanceKm;

/// The Supply Ledger: relief centres, what they hold, what they need, and
/// donations on their way. Stock is never one overwritten number: it is the
/// sum of every change (+ or −), so edits made offline on two phones merge
/// with nothing lost, and the list of changes is the audit trail.

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

DateTime _time(Object? ms) => DateTime.fromMillisecondsSinceEpoch((ms as num?)?.toInt() ?? 0);

/// The standard items, each with the unit it is counted in.
enum SupplyItem {
  water('Water', 'bottles', Icons.water_drop_rounded),
  rice('Rice', 'kg', Icons.rice_bowl_rounded),
  instantFood('Instant food', 'packs', Icons.ramen_dining_rounded),
  babyFormula('Baby formula', 'tins', Icons.baby_changing_station_rounded),
  diapers('Diapers', 'packs', Icons.child_friendly_rounded),
  pads('Sanitary pads', 'packs', Icons.female_rounded),
  blankets('Blankets', 'pcs', Icons.bed_rounded),
  mats('Sleeping mats', 'pcs', Icons.airline_seat_flat_rounded),
  medKits('Medicine kits', 'kits', Icons.medical_services_rounded),
  clothes('Clothes', 'sets', Icons.checkroom_rounded),
  hygiene('Hygiene kits', 'kits', Icons.soap_rounded);

  const SupplyItem(this.label, this.unit, this.icon);
  final String label;
  final String unit;
  final IconData icon;
}

/// Who runs a centre.
enum CentreKind {
  school('School', Icons.school_rounded),
  mosque('Mosque', Icons.mosque_rounded),
  hall('Community hall', Icons.holiday_village_rounded),
  aidGroup('Aid group', Icons.volunteer_activism_rounded),
  welfare('Welfare office', Icons.account_balance_rounded),
  other('Other', Icons.store_rounded);

  const CentreKind(this.label, this.icon);
  final String label;
  final IconData icon;
}

Map<String, Object?> _itemsToJson(Map<SupplyItem, int> m) => {for (final e in m.entries) e.key.name: e.value};

Map<SupplyItem, int> _itemsFromJson(Object? j) {
  final out = <SupplyItem, int>{};
  if (j is! Map) return out;
  for (final e in j.entries) {
    final item = SupplyItem.values.where((v) => v.name == e.key).firstOrNull;
    final n = (e.value as num?)?.toInt() ?? 0;
    if (item != null && n > 0) out[item] = n;
  }
  return out;
}

/// A relief centre. [needed] is how much of each item it wants to hold.
class Centre {
  final String id;
  final String eventId;
  final String name;
  final CentreKind kind;
  final double lat;
  final double lng;
  final String contact;
  final Map<SupplyItem, int> needed;
  final DateTime updatedAt;
  final int version;

  const Centre({
    required this.id,
    required this.eventId,
    required this.name,
    required this.kind,
    required this.lat,
    required this.lng,
    this.contact = '',
    this.needed = const {},
    required this.updatedAt,
    this.version = 1,
  });

  Centre copyWith({Map<SupplyItem, int>? needed, DateTime? updatedAt, int? version}) => Centre(
    id: id,
    eventId: eventId,
    name: name,
    kind: kind,
    lat: lat,
    lng: lng,
    contact: contact,
    needed: needed ?? this.needed,
    updatedAt: updatedAt ?? this.updatedAt,
    version: version ?? this.version,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'eventId': eventId,
    'name': name,
    'kind': kind.name,
    'lat': lat,
    'lng': lng,
    'contact': contact,
    'needed': _itemsToJson(needed),
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'version': version,
  };

  factory Centre.fromJson(Map<String, Object?> j) => Centre(
    id: j['id'] as String,
    eventId: j['eventId'] as String? ?? '',
    name: j['name'] as String? ?? '',
    kind: _byName(CentreKind.values, j['kind'], CentreKind.other),
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    contact: j['contact'] as String? ?? '',
    needed: _itemsFromJson(j['needed']),
    updatedAt: _time(j['updatedAt']),
    version: (j['version'] as num?)?.toInt() ?? 1,
  );
}

/// Why stock changed.
enum MoveReason {
  counted('Counted'),
  received('Received'),
  sent('Sent out'),
  givenOut('Given out'),
  returned('Came back');

  const MoveReason(this.label);
  final String label;
}

/// One change to one item at one centre. Never edited, only added.
class StockMove {
  final String id;
  final String eventId;
  final String centreId;
  final SupplyItem item;
  final int delta;
  final MoveReason reason;
  final String byId;
  final String byName;
  final DateTime at;
  final String? donationId;

  const StockMove({
    required this.id,
    required this.eventId,
    required this.centreId,
    required this.item,
    required this.delta,
    required this.reason,
    required this.byId,
    required this.byName,
    required this.at,
    this.donationId,
  });

  Map<String, Object?> toJson() => {
    'id': id,
    'eventId': eventId,
    'centreId': centreId,
    'item': item.name,
    'delta': delta,
    'reason': reason.name,
    'byId': byId,
    'byName': byName,
    'at': at.millisecondsSinceEpoch,
    if (donationId != null) 'donationId': donationId,
  };

  factory StockMove.fromJson(Map<String, Object?> j) => StockMove(
    id: j['id'] as String,
    eventId: j['eventId'] as String? ?? '',
    centreId: j['centreId'] as String? ?? '',
    item: _byName(SupplyItem.values, j['item'], SupplyItem.water),
    delta: (j['delta'] as num?)?.toInt() ?? 0,
    reason: _byName(MoveReason.values, j['reason'], MoveReason.counted),
    byId: j['byId'] as String? ?? '',
    byName: j['byName'] as String? ?? '',
    at: _time(j['at']),
    donationId: j['donationId'] as String?,
  );
}

/// pledged → on the way → received, or cancelled. Only moves forward.
enum DonationStatus {
  pledged('Pledged', Icons.handshake_rounded),
  inTransit('On the way', Icons.local_shipping_rounded),
  received('Received', Icons.inventory_rounded),
  cancelled('Cancelled', Icons.block_rounded);

  const DonationStatus(this.label, this.icon);
  final String label;
  final IconData icon;

  bool get isOpen => this == pledged || this == inTransit;
}

bool canMoveDonation(DonationStatus from, DonationStatus to) => switch (from) {
  DonationStatus.pledged => to != DonationStatus.pledged,
  DonationStatus.inTransit => to == DonationStatus.received || to == DonationStatus.cancelled,
  DonationStatus.received || DonationStatus.cancelled => false,
};

class DonationStep {
  final DonationStatus status;
  final String byName;
  final DateTime at;
  const DonationStep({required this.status, required this.byName, required this.at});

  Map<String, Object?> toJson() => {'status': status.name, 'byName': byName, 'at': at.millisecondsSinceEpoch};

  factory DonationStep.fromJson(Map<String, Object?> j) =>
      DonationStep(status: _byName(DonationStatus.values, j['status'], DonationStatus.pledged), byName: j['byName'] as String? ?? '', at: _time(j['at']));
}

/// Goods on their way to a centre: from a donor, or moved from another
/// centre ([fromCentreId] set). The [code] is checked when the goods arrive,
/// so nothing goes missing on the way.
class Donation {
  final String id;
  final String eventId;
  final String centreId;
  final String? fromCentreId;
  final String donorId;
  final String donorName;
  final Map<SupplyItem, int> items;

  /// What actually arrived, once received. Can be less than [items].
  final Map<SupplyItem, int> received;
  final DonationStatus status;
  final String code;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version;
  final List<DonationStep> history;

  const Donation({
    required this.id,
    required this.eventId,
    required this.centreId,
    this.fromCentreId,
    required this.donorId,
    required this.donorName,
    required this.items,
    this.received = const {},
    required this.status,
    required this.code,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.history = const [],
  });

  bool get isTransfer => fromCentreId != null;

  int get total => items.values.fold(0, (a, b) => a + b);

  Donation copyWith({DonationStatus? status, Map<SupplyItem, int>? received, DateTime? updatedAt, int? version, List<DonationStep>? history}) => Donation(
    id: id,
    eventId: eventId,
    centreId: centreId,
    fromCentreId: fromCentreId,
    donorId: donorId,
    donorName: donorName,
    items: items,
    received: received ?? this.received,
    status: status ?? this.status,
    code: code,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    version: version ?? this.version,
    history: history ?? this.history,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'eventId': eventId,
    'centreId': centreId,
    if (fromCentreId != null) 'fromCentreId': fromCentreId,
    'donorId': donorId,
    'donorName': donorName,
    'items': _itemsToJson(items),
    if (received.isNotEmpty) 'received': _itemsToJson(received),
    'status': status.name,
    'code': code,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'version': version,
    'history': [for (final h in history) h.toJson()],
  };

  factory Donation.fromJson(Map<String, Object?> j) => Donation(
    id: j['id'] as String,
    eventId: j['eventId'] as String? ?? '',
    centreId: j['centreId'] as String? ?? '',
    fromCentreId: j['fromCentreId'] as String?,
    donorId: j['donorId'] as String? ?? '',
    donorName: j['donorName'] as String? ?? '',
    items: _itemsFromJson(j['items']),
    received: _itemsFromJson(j['received']),
    status: _byName(DonationStatus.values, j['status'], DonationStatus.pledged),
    code: j['code'] as String? ?? '',
    createdAt: _time(j['createdAt']),
    updatedAt: _time(j['updatedAt']),
    version: (j['version'] as num?)?.toInt() ?? 1,
    history: [for (final h in (j['history'] as List? ?? const [])) DonationStep.fromJson((h as Map).cast<String, Object?>())],
  );
}

// ------------------------------------------------------------ codes

/// No 0/O, 1/I/L: easy to read out and type.
const _codeChars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/// A six-character receipt code, such as "K7P4QX".
String newDonationCode([math.Random? rnd]) {
  final r = rnd ?? math.Random.secure();
  return String.fromCharCodes([for (var i = 0; i < 6; i++) _codeChars.codeUnitAt(r.nextInt(_codeChars.length))]);
}

/// Upper case, no spaces or dashes; O read as 0 is not in the set, so it is
/// left as typed and simply won't match.
String normaliseCode(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// "K7P 4QX", easier to read aloud.
String showCode(String code) => code.length == 6 ? '${code.substring(0, 3)} ${code.substring(3)}' : code;

// ------------------------------------------------------------ the ledger

/// How full a centre is on one item.
enum Level {
  short('Short', Icons.priority_high_rounded),
  low('Low', Icons.trending_down_rounded),
  ok('Enough', Icons.check_rounded),
  spare('Spare', Icons.add_rounded);

  const Level(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// One item at one centre.
class Gap {
  final Centre centre;
  final SupplyItem item;
  final int onHand;
  final int needed;

  /// Pledged or on the way, not yet received.
  final int incoming;

  const Gap({required this.centre, required this.item, required this.onHand, required this.needed, required this.incoming});

  /// Still missing after what is on the way arrives.
  int get short => math.max(0, needed - onHand - incoming);

  /// More than the centre needs, ready to move elsewhere.
  int get spare => math.max(0, onHand - needed);

  /// Share of the need covered, counting what is on the way.
  double get cover => needed == 0 ? 1 : (onHand + incoming) / needed;

  Level get level {
    if (spare > 0) return Level.spare;
    if (short == 0) return Level.ok;
    return cover < 0.5 ? Level.short : Level.low;
  }
}

/// The level of a cover share, with the same cut-offs as one item's level.
Level coverLevel(double share) => share >= 1
    ? Level.ok
    : share < 0.5
    ? Level.short
    : Level.low;

/// A suggested move of spare stock to a centre that is short.
class Transfer {
  final SupplyItem item;
  final Centre from;
  final Centre to;
  final int qty;
  final double km;
  const Transfer({required this.item, required this.from, required this.to, required this.qty, required this.km});
}

/// A pledge line that would give a centre more than it needs.
class Oversupply {
  final SupplyItem item;

  /// How much this centre still needs of it (can be 0).
  final int stillNeeded;

  /// How much would be extra.
  final int extra;

  /// The centre most short of it, if any.
  final Centre? better;
  final int betterShort;

  const Oversupply({required this.item, required this.stillNeeded, required this.extra, this.better, this.betterShort = 0});
}

/// Everything known about supplies in one crisis, worked out from the
/// centres, the stock changes and the open donations.
class Ledger {
  final List<Centre> centres;
  final Map<String, Map<SupplyItem, int>> _onHand;
  final Map<String, Map<SupplyItem, int>> _incoming;

  Ledger._(this.centres, this._onHand, this._incoming);

  factory Ledger.from(Iterable<Centre> centres, Iterable<StockMove> moves, Iterable<Donation> donations) {
    final onHand = <String, Map<SupplyItem, int>>{};
    for (final m in moves) {
      final c = onHand.putIfAbsent(m.centreId, () => {});
      c[m.item] = (c[m.item] ?? 0) + m.delta;
    }
    final incoming = <String, Map<SupplyItem, int>>{};
    for (final d in donations) {
      if (!d.status.isOpen) continue;
      final c = incoming.putIfAbsent(d.centreId, () => {});
      d.items.forEach((item, n) => c[item] = (c[item] ?? 0) + n);
    }
    return Ledger._(centres.toList()..sort((a, b) => a.name.compareTo(b.name)), onHand, incoming);
  }

  Centre? centre(String id) {
    for (final c in centres) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Never below zero, even if counts disagree.
  int onHand(String centreId, SupplyItem item) => math.max(0, _onHand[centreId]?[item] ?? 0);

  int incoming(String centreId, SupplyItem item) => _incoming[centreId]?[item] ?? 0;

  Gap gap(Centre c, SupplyItem item) => Gap(centre: c, item: item, onHand: onHand(c.id, item), needed: c.needed[item] ?? 0, incoming: incoming(c.id, item));

  /// The items a centre needs or holds, most short first.
  List<Gap> gapsOf(Centre c) {
    final items = {
      ...c.needed.keys,
      for (final e in (_onHand[c.id] ?? const <SupplyItem, int>{}).entries)
        if (e.value > 0) e.key,
      ...?_incoming[c.id]?.keys,
    };
    final l = [for (final i in items) gap(c, i)];
    l.sort(_byNeed);
    return l;
  }

  static int _byNeed(Gap a, Gap b) {
    final c = a.cover.compareTo(b.cover);
    return c != 0 ? c : b.short.compareTo(a.short);
  }

  /// Every item that is still short somewhere, worst first.
  List<Gap> get shortages => [
    for (final c in centres)
      for (final g in gapsOf(c))
        if (g.short > 0) g,
  ]..sort(_byNeed);

  int shortCount(Centre c) => gapsOf(c).where((g) => g.short > 0).length;

  /// How much of what [c] needs is there or on the way (open pledges count,
  /// as on the cover bars). Spare of one item never covers another. Null when
  /// the centre needs nothing.
  double? coverOf(Centre c) => _cover([c]);

  /// The same over every centre, weighted by how much each needs.
  double? coverAll() => _cover(centres);

  double? _cover(Iterable<Centre> list) {
    var need = 0;
    var have = 0;
    for (final c in list) {
      for (final e in c.needed.entries) {
        if (e.value <= 0) continue;
        need += e.value;
        have += math.min(onHand(c.id, e.key) + incoming(c.id, e.key), e.value);
      }
    }
    return need == 0 ? null : have / need;
  }

  /// Spare stock matched to the centres that lack it, nearest spare first.
  /// Each centre's spare is shared out once, worst shortage first.
  List<Transfer> transfers() {
    final out = <Transfer>[];
    final spareLeft = <(String, SupplyItem), int>{
      for (final c in centres)
        for (final g in gapsOf(c))
          if (g.spare > 0) (c.id, g.item): g.spare,
    };
    for (final need in shortages) {
      var left = need.short;
      final givers = [
        for (final c in centres)
          if (c.id != need.centre.id && (spareLeft[(c.id, need.item)] ?? 0) > 0) c,
      ]..sort((a, b) => _km(a, need.centre).compareTo(_km(b, need.centre)));
      for (final from in givers) {
        if (left == 0) break;
        final have = spareLeft[(from.id, need.item)]!;
        final qty = math.min(have, left);
        spareLeft[(from.id, need.item)] = have - qty;
        left -= qty;
        out.add(Transfer(item: need.item, from: from, to: need.centre, qty: qty, km: _km(from, need.centre)));
      }
    }
    return out;
  }

  static double _km(Centre a, Centre b) => distanceKm(a.lat, a.lng, b.lat, b.lng);

  /// The duplicate-pledge check: which lines of a pledge to [centreId] would
  /// give it more than it needs, and where else they are wanted.
  List<Oversupply> check(String centreId, Map<SupplyItem, int> items) {
    final c = centre(centreId);
    if (c == null) return const [];
    final out = <Oversupply>[];
    items.forEach((item, qty) {
      if (qty <= 0) return;
      final g = gap(c, item);
      final extra = g.onHand + g.incoming + qty - g.needed;
      if (extra <= 0) return;
      Gap? best;
      for (final other in centres) {
        if (other.id == c.id) continue;
        final og = gap(other, item);
        if (og.short > 0 && (best == null || og.short > best.short)) best = og;
      }
      out.add(Oversupply(item: item, stillNeeded: g.short, extra: math.min(extra, qty), better: best?.centre, betterShort: best?.short ?? 0));
    });
    return out;
  }
}
