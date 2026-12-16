import 'dart:math' as math;

import '../domain/models.dart';

/// Demo data for a made-up flood. Every place, person and note here is
/// fictional; only the region (Melaka) is real. Phone numbers are left out on
/// purpose so no real number is shown.
class DemoData {
  final CrisisEvent event;
  final List<Need> needs;
  final List<Offer> offers;
  const DemoData(this.event, this.needs, this.offers);
}

const demoEventId = 'demo-flood-sungai-rimbun';

DemoData buildDemo(DateTime now, {int needCount = 40, int volunteerCount = 15, int seed = 7}) {
  final rnd = math.Random(seed);
  const lat0 = 2.2400, lng0 = 102.2700;

  final event = CrisisEvent(
    id: demoEventId,
    name: 'Sungai Rimbun flood',
    type: CrisisType.flood,
    area: 'Melaka · demo, fictional village',
    lat: lat0,
    lng: lng0,
    startedAt: now.subtract(const Duration(hours: 6)),
    demo: true,
  );

  double jitter(double spread) => (rnd.nextDouble() * 2 - 1) * spread;
  T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];

  const first = [
    'Aminah',
    'Rosli',
    'Siti',
    'Hafiz',
    'Mei Ling',
    'Kumar',
    'Nurul',
    'Azman',
    'Priya',
    'Wei Jie',
    'Faridah',
    'Hassan',
    'Lakshmi',
    'Zul',
    'Ah Kow',
    'Salmah',
    'Iskandar',
    'Devi',
    'Kamal',
    'Yusof',
  ];
  String name() => '${pick(first)} ${String.fromCharCode(65 + rnd.nextInt(26))}.';

  const notes = {
    NeedCategory.rescue: ['Water at knee level, rising', 'Stuck on the roof', 'Cannot walk out, water too deep', 'Car stalled in water'],
    NeedCategory.medical: ['Needs insulin', 'High fever, no transport', 'Out of blood pressure medicine', 'Small cut, needs dressing'],
    NeedCategory.water: ['No clean drinking water', 'Tap water is brown', 'Need water for baby formula'],
    NeedCategory.food: ['No food since morning', 'Kitchen flooded', 'Need halal food packs'],
    NeedCategory.shelter: ['House flooded, need a place to sleep', 'Roof leaking badly'],
    NeedCategory.transport: ['Need a ride to the relief centre', 'Need to reach the clinic'],
    NeedCategory.other: ['Need help moving furniture up', 'Need help clearing mud', 'Lost phone charger, need power bank'],
  };
  const catPool = [
    NeedCategory.rescue,
    NeedCategory.rescue,
    NeedCategory.rescue,
    NeedCategory.rescue,
    NeedCategory.medical,
    NeedCategory.medical,
    NeedCategory.medical,
    NeedCategory.water,
    NeedCategory.water,
    NeedCategory.water,
    NeedCategory.food,
    NeedCategory.food,
    NeedCategory.food,
    NeedCategory.shelter,
    NeedCategory.shelter,
    NeedCategory.transport,
    NeedCategory.transport,
    NeedCategory.other,
    NeedCategory.other,
  ];

  final offers = <Offer>[];
  const kits = [
    {Capability.boat, Capability.hands},
    {Capability.boat},
    {Capability.fourByFour, Capability.hands},
    {Capability.fourByFour},
    {Capability.lorry, Capability.hands},
    {Capability.medic},
    {Capability.medic, Capability.fourByFour},
    {Capability.cook},
    {Capability.cook, Capability.hands},
    {Capability.shelter},
    {Capability.hands},
  ];
  for (var i = 0; i < volunteerCount; i++) {
    final created = now.subtract(Duration(minutes: 30 + rnd.nextInt(300)));
    offers.add(
      Offer(
        id: 'demo-offer-$i',
        eventId: event.id,
        userId: 'demo-user-v$i',
        name: name(),
        capabilities: kits[i % kits.length],
        radiusKm: [3.0, 5.0, 8.0, 10.0][rnd.nextInt(4)],
        availableUntil: now.add(Duration(hours: 4 + rnd.nextInt(12))),
        lat: lat0 + jitter(0.03),
        lng: lng0 + jitter(0.03),
        note: '',
        phone: null,
        createdAt: created,
        updatedAt: created,
        version: 1,
      ),
    );
  }

  final needs = <Need>[];
  for (var i = 0; i < needCount; i++) {
    final cat = pick(catPool);
    final created = now.subtract(Duration(minutes: 5 + rnd.nextInt(355)));
    final flags = <NeedFlag>{
      for (final f in NeedFlag.values)
        if (rnd.nextDouble() < 0.07) f,
    };
    final poster = name();
    final posterId = 'demo-user-n$i';
    final history = [StatusStep(status: NeedStatus.open, byId: posterId, byName: poster, at: created)];
    var status = NeedStatus.open;
    String? claimedId, claimedName;
    final roll = rnd.nextDouble();
    if (roll < 0.30) {
      // Handled by one of the volunteers.
      final v = offers[rnd.nextInt(offers.length)];
      claimedId = v.userId;
      claimedName = v.name;
      final claimAt = created.add(Duration(minutes: 3 + rnd.nextInt(20)));
      history.add(StatusStep(status: NeedStatus.claimed, byId: v.userId, byName: v.name, at: claimAt));
      status = NeedStatus.claimed;
      if (roll < 0.18) {
        history.add(StatusStep(status: NeedStatus.onTheWay, byId: v.userId, byName: v.name, at: claimAt.add(const Duration(minutes: 4))));
        status = NeedStatus.onTheWay;
      }
      if (roll < 0.10) {
        history.add(StatusStep(status: NeedStatus.done, byId: v.userId, byName: v.name, at: claimAt.add(const Duration(minutes: 40))));
        status = NeedStatus.done;
      }
    }
    final updated = history.last.at.isAfter(now) ? now : history.last.at;
    needs.add(
      Need(
        id: 'demo-need-$i',
        eventId: event.id,
        category: cat,
        people: [1, 1, 2, 2, 3, 4, 5][rnd.nextInt(7)],
        flags: flags,
        lat: lat0 + jitter(0.025),
        lng: lng0 + jitter(0.025),
        note: pick(notes[cat]!),
        phone: null,
        status: status,
        createdById: posterId,
        createdByName: poster,
        claimedById: claimedId,
        claimedByName: claimedName,
        createdAt: created,
        updatedAt: updated,
        version: history.length,
        history: [for (final h in history) h.at.isAfter(now) ? StatusStep(status: h.status, byId: h.byId, byName: h.byName, at: now) : h],
      ),
    );
  }
  return DemoData(event, needs, offers);
}

const demoFireId = 'demo-fire-seri-cempaka';

/// The second demo crisis: a small house fire, to show Sanad is not only for
/// floods. Hand-written and fictional.
DemoData buildFireDemo(DateTime now) {
  const lat0 = 2.2585, lng0 = 102.2445;
  final start = now.subtract(const Duration(hours: 3));
  final event = CrisisEvent(
    id: demoFireId,
    name: 'Taman Seri Cempaka fire',
    type: CrisisType.fire,
    area: 'Melaka · demo, fictional housing area',
    lat: lat0,
    lng: lng0,
    startedAt: start,
    demo: true,
  );
  Offer offer(int i, String name, Set<Capability> caps, double dLat, double dLng) => Offer(
    id: 'demo-fire-offer-$i',
    eventId: event.id,
    userId: 'demo-fire-v$i',
    name: name,
    capabilities: caps,
    radiusKm: 5,
    availableUntil: now.add(const Duration(hours: 8)),
    lat: lat0 + dLat,
    lng: lng0 + dLng,
    note: '',
    phone: null,
    createdAt: start.add(Duration(minutes: 20 + i * 10)),
    updatedAt: start.add(Duration(minutes: 20 + i * 10)),
    version: 1,
  );
  final offers = [
    offer(0, 'Halimah K.', {Capability.shelter, Capability.cook}, 0.004, -0.003),
    offer(1, 'Dr. Arun P.', {Capability.medic, Capability.driver}, -0.006, 0.002),
    offer(2, 'Badrul S.', {Capability.lorry, Capability.hands}, 0.002, 0.007),
    offer(3, 'Chong W.', {Capability.hands}, -0.003, -0.005),
  ];
  Need need(int i, NeedCategory c, int people, Set<NeedFlag> flags, String note, int minsAgo, double dLat, double dLng, String poster) {
    final at = now.subtract(Duration(minutes: minsAgo));
    return Need(
      id: 'demo-fire-need-$i',
      eventId: event.id,
      category: c,
      people: people,
      flags: flags,
      lat: lat0 + dLat,
      lng: lng0 + dLng,
      note: note,
      phone: null,
      status: NeedStatus.open,
      createdById: 'demo-fire-n$i',
      createdByName: poster,
      claimedById: null,
      claimedByName: null,
      createdAt: at,
      updatedAt: at,
      version: 1,
      history: [StatusStep(status: NeedStatus.open, byId: 'demo-fire-n$i', byName: poster, at: at)],
    );
  }

  final needs = [
    need(0, NeedCategory.shelter, 5, {NeedFlag.child}, 'House burnt, family needs a place tonight', 150, 0.0004, 0.0003, 'Rahman A.'),
    need(1, NeedCategory.medical, 1, {}, 'Small burn on the hand, needs dressing', 120, 0.0008, -0.0004, 'Ika S.'),
    need(2, NeedCategory.food, 5, {NeedFlag.child}, 'No kitchen, need dinner', 90, 0.0004, 0.0003, 'Rahman A.'),
    need(3, NeedCategory.care, 1, {NeedFlag.elderly}, 'Neighbour, 78, shaken and alone', 60, -0.0010, 0.0006, 'Tan L.'),
    need(4, NeedCategory.cleanup, 3, {}, 'Need help moving things out of the ash', 45, 0.0006, 0.0009, 'Sarimah B.'),
    need(5, NeedCategory.transport, 2, {}, 'Need a ride to the relief centre', 30, -0.0004, -0.0011, 'Gopal R.'),
  ];
  return DemoData(event, needs, offers);
}
