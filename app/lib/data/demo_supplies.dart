import '../domain/supplies.dart';
import 'demo_bulletins.dart' show demoCoordName;
import 'seed.dart' show demoEventId, demoFireId;

/// Demo relief centres and stock for the two made-up crises. Every centre,
/// person and number here is fictional. The flood is set up for the demo
/// story: the school hall has spare water and the mosque is short of it.
class DemoSupplies {
  final List<Centre> centres;
  final List<StockMove> moves;
  final List<Donation> donations;
  const DemoSupplies(this.centres, this.moves, this.donations);
}

DemoSupplies buildDemoSupplies(DateTime now) {
  final centres = <Centre>[];
  final moves = <StockMove>[];
  final donations = <Donation>[];
  final start = now.subtract(const Duration(hours: 5));

  Centre centre(String id, String event, String name, CentreKind kind, double lat, double lng, String contact, Map<SupplyItem, int> needed) {
    final c = Centre(id: id, eventId: event, name: name, kind: kind, lat: lat, lng: lng, contact: contact, needed: needed, updatedAt: start);
    centres.add(c);
    return c;
  }

  var n = 0;
  StockMove move(Centre c, SupplyItem item, int delta, MoveReason reason, DateTime at, {String by = demoCoordName, String? donationId}) {
    final m = StockMove(
      id: 'demo-move-${n++}',
      eventId: c.eventId,
      centreId: c.id,
      item: item,
      delta: delta,
      reason: reason,
      byId: 'demo-coord',
      byName: by,
      at: at,
      donationId: donationId,
    );
    moves.add(m);
    return m;
  }

  /// The first count, then what was given out since, ending at [onHand].
  void stock(Centre c, Map<SupplyItem, int> onHand, {Map<SupplyItem, int> givenOut = const {}}) {
    onHand.forEach((item, q) {
      final out = givenOut[item] ?? 0;
      move(c, item, q + out, MoveReason.counted, start);
      if (out > 0) move(c, item, -out, MoveReason.givenOut, now.subtract(const Duration(hours: 2)));
    });
  }

  Donation donation(String id, Centre to, String donor, Map<SupplyItem, int> items, DonationStatus status, String code, Duration age, {Centre? from}) {
    final at = now.subtract(age);
    final steps = [
      DonationStep(status: DonationStatus.pledged, byName: donor, at: at),
      if (status == DonationStatus.inTransit || status == DonationStatus.received)
        DonationStep(status: DonationStatus.inTransit, byName: donor, at: at.add(const Duration(minutes: 30))),
      if (status == DonationStatus.received) DonationStep(status: DonationStatus.received, byName: demoCoordName, at: at.add(const Duration(hours: 1))),
    ];
    final d = Donation(
      id: id,
      eventId: to.eventId,
      centreId: to.id,
      fromCentreId: from?.id,
      donorId: 'demo-donor-$id',
      donorName: donor,
      items: items,
      received: status == DonationStatus.received ? items : const {},
      status: status,
      code: code,
      createdAt: at,
      updatedAt: steps.last.at,
      version: steps.length,
      history: steps,
    );
    donations.add(d);
    return d;
  }

  // ---------------------------------------------------- the flood

  final school = centre('demo-centre-school', demoEventId, 'SK Sungai Rimbun hall', CentreKind.school, 2.2420, 102.2735, 'Ask for Pn. Salmah', {
    SupplyItem.water: 300,
    SupplyItem.rice: 100,
    SupplyItem.instantFood: 150,
    SupplyItem.blankets: 120,
    SupplyItem.mats: 120,
  });
  final mosque = centre('demo-centre-mosque', demoEventId, 'Masjid Al-Hidayah', CentreKind.mosque, 2.2375, 102.2770, 'Ask for En. Yusof', {
    SupplyItem.water: 240,
    SupplyItem.rice: 80,
    SupplyItem.babyFormula: 30,
    SupplyItem.diapers: 40,
    SupplyItem.pads: 40,
    SupplyItem.hygiene: 50,
  });
  final hall = centre('demo-centre-hall', demoEventId, 'Dewan Kampung Rimbun', CentreKind.hall, 2.2300, 102.2640, 'Ask for En. Kamal', {
    SupplyItem.water: 200,
    SupplyItem.blankets: 150,
    SupplyItem.mats: 100,
    SupplyItem.clothes: 80,
    SupplyItem.medKits: 20,
  });
  final store = centre('demo-centre-store', demoEventId, 'Rimbun Youth Aid store', CentreKind.aidGroup, 2.2530, 102.2830, 'Ask for Cik Nurul', {
    SupplyItem.water: 100,
    SupplyItem.rice: 50,
    SupplyItem.blankets: 50,
  });

  // A pledge of water the school received after its first count.
  final got = donation('demo-don-1', school, 'Wei Jie L.', {SupplyItem.water: 120}, DonationStatus.received, 'WJ7K2M', const Duration(hours: 4));
  stock(
    school,
    {SupplyItem.water: 400, SupplyItem.rice: 90, SupplyItem.instantFood: 140, SupplyItem.blankets: 60, SupplyItem.mats: 130},
    givenOut: {SupplyItem.water: 60, SupplyItem.instantFood: 30},
  );
  move(school, SupplyItem.water, 120, MoveReason.received, got.updatedAt, donationId: got.id);

  stock(
    mosque,
    {SupplyItem.water: 20, SupplyItem.rice: 85, SupplyItem.babyFormula: 18, SupplyItem.diapers: 28, SupplyItem.pads: 10, SupplyItem.hygiene: 45},
    givenOut: {SupplyItem.water: 80, SupplyItem.babyFormula: 10},
  );
  stock(
    hall,
    {SupplyItem.water: 210, SupplyItem.blankets: 40, SupplyItem.mats: 30, SupplyItem.clothes: 85, SupplyItem.medKits: 12},
    givenOut: {SupplyItem.blankets: 20},
  );
  stock(store, {SupplyItem.water: 140, SupplyItem.rice: 260, SupplyItem.blankets: 110, SupplyItem.babyFormula: 20, SupplyItem.instantFood: 200});

  donation('demo-don-2', mosque, 'Siti R.', {SupplyItem.water: 40, SupplyItem.diapers: 6}, DonationStatus.pledged, 'SR4QX9', const Duration(minutes: 50));
  donation('demo-don-3', hall, 'Kumar S.', {SupplyItem.blankets: 30}, DonationStatus.inTransit, 'KS9PT3', const Duration(hours: 1, minutes: 30));

  // ---------------------------------------------------- the fire

  final surau = centre('demo-centre-surau', demoFireId, 'Surau Taman Seri Cempaka', CentreKind.mosque, 2.2600, 102.2460, 'Ask for En. Iskandar', {
    SupplyItem.clothes: 20,
    SupplyItem.blankets: 10,
    SupplyItem.hygiene: 8,
    SupplyItem.instantFood: 30,
  });
  stock(surau, {SupplyItem.clothes: 6, SupplyItem.blankets: 10, SupplyItem.hygiene: 2, SupplyItem.instantFood: 24});
  donation('demo-don-4', surau, 'Devi K.', {SupplyItem.clothes: 8}, DonationStatus.pledged, 'DK3MW8', const Duration(minutes: 40));

  return DemoSupplies(centres, moves, donations);
}
