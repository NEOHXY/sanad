import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/data/demo_supplies.dart';
import 'package:sanad/data/seed.dart';
import 'package:sanad/domain/bulletins.dart';
import 'package:sanad/domain/supplies.dart';

final now = DateTime(2026, 12, 17, 12);

Centre centre(String id, {double lat = 2.24, double lng = 102.27, Map<SupplyItem, int> needed = const {}}) =>
    Centre(id: id, eventId: 'e1', name: id, kind: CentreKind.school, lat: lat, lng: lng, needed: needed, updatedAt: now);

var _n = 0;
StockMove move(String centreId, SupplyItem item, int delta, {MoveReason reason = MoveReason.counted}) =>
    StockMove(id: 'm${_n++}', eventId: 'e1', centreId: centreId, item: item, delta: delta, reason: reason, byId: 'u', byName: 'U', at: now);

Donation donation(String centreId, Map<SupplyItem, int> items, {DonationStatus status = DonationStatus.pledged, String code = 'ABC234'}) => Donation(
  id: 'd${_n++}',
  eventId: 'e1',
  centreId: centreId,
  donorId: 'u',
  donorName: 'U',
  items: items,
  status: status,
  code: code,
  createdAt: now,
  updatedAt: now,
);

void main() {
  group('stock', () {
    test('is the sum of every change, never below zero', () {
      final a = centre('a');
      final l = Ledger.from(
        [a],
        [move('a', SupplyItem.water, 100), move('a', SupplyItem.water, -30, reason: MoveReason.givenOut), move('a', SupplyItem.rice, -5)],
        [],
      );
      expect(l.onHand('a', SupplyItem.water), 70);
      expect(l.onHand('a', SupplyItem.rice), 0);
    });

    test('changes made on two phones merge with nothing lost', () {
      // Phone 1 gave out 20, phone 2 received 50, both from a count of 100.
      final moves = [move('a', SupplyItem.water, 100), move('a', SupplyItem.water, -20), move('a', SupplyItem.water, 50)];
      final l1 = Ledger.from([centre('a')], moves, []);
      final l2 = Ledger.from([centre('a')], moves.reversed, []);
      expect(l1.onHand('a', SupplyItem.water), 130);
      expect(l2.onHand('a', SupplyItem.water), 130);
    });

    test('open donations count as incoming; closed ones do not', () {
      final a = centre('a', needed: {SupplyItem.water: 100});
      final l = Ledger.from([a], [move('a', SupplyItem.water, 40)], [
        donation('a', {SupplyItem.water: 30}),
        donation('a', {SupplyItem.water: 10}, status: DonationStatus.inTransit),
        donation('a', {SupplyItem.water: 99}, status: DonationStatus.cancelled),
        donation('a', {SupplyItem.water: 99}, status: DonationStatus.received),
      ]);
      final g = l.gap(a, SupplyItem.water);
      expect(g.incoming, 40);
      expect(g.short, 20);
    });
  });

  group('levels', () {
    Gap gap(int onHand, int needed, [int incoming = 0]) => Gap(centre: centre('a'), item: SupplyItem.water, onHand: onHand, needed: needed, incoming: incoming);

    test('short under half, low under the need, enough, spare over', () {
      expect(gap(40, 100).level, Level.short);
      expect(gap(60, 100).level, Level.low);
      expect(gap(100, 100).level, Level.ok);
      expect(gap(130, 100).level, Level.spare);
      expect(gap(130, 100).spare, 30);
    });

    test('what is on the way lifts a centre out of short', () {
      expect(gap(40, 100, 20).level, Level.low);
      expect(gap(40, 100, 60).level, Level.ok);
    });

    test('an item with no need set is spare if any is held', () {
      expect(gap(20, 0).level, Level.spare);
      expect(gap(0, 0).level, Level.ok);
    });
  });

  group('transfers', () {
    test('spare goes to the centre short, nearest spare first', () {
      final short = centre('short', needed: {SupplyItem.water: 100});
      final near = centre('near', lat: 2.241, needed: {SupplyItem.water: 10});
      final far = centre('far', lat: 2.30, needed: {SupplyItem.water: 10});
      final l = Ledger.from(
        [short, near, far],
        [move('short', SupplyItem.water, 10), move('near', SupplyItem.water, 50), move('far', SupplyItem.water, 200)],
        [],
      );
      final t = l.transfers();
      expect(t.length, 2);
      expect((t[0].from.id, t[0].qty), ('near', 40));
      expect((t[1].from.id, t[1].qty), ('far', 50));
      expect(t.every((x) => x.to.id == 'short'), isTrue);
    });

    test('one centre\'s spare is never promised twice', () {
      final a = centre('a', needed: {SupplyItem.rice: 50});
      final b = centre('b', needed: {SupplyItem.rice: 50});
      final giver = centre('g', needed: {SupplyItem.rice: 0});
      final l = Ledger.from([a, b, giver], [move('g', SupplyItem.rice, 60)], []);
      final total = l.transfers().fold(0, (sum, x) => sum + x.qty);
      expect(total, 60);
    });

    test('demo: the school hall\'s spare water goes to the mosque first', () {
      final d = buildDemoSupplies(now);
      final l = Ledger.from(d.centres.where((c) => c.eventId == demoEventId), d.moves, d.donations);
      expect(l.transfers().first.item, SupplyItem.water);
      final water = l.transfers().where((x) => x.item == SupplyItem.water).toList();
      expect(water.first.from.id, 'demo-centre-school');
      expect(water.first.to.id, 'demo-centre-mosque');
      expect(water.first.qty, 180);
    });
  });

  group('duplicate pledge check', () {
    final a = centre('a', needed: {SupplyItem.water: 100});
    final b = centre('b', needed: {SupplyItem.water: 100});
    final l = Ledger.from([a, b], [move('a', SupplyItem.water, 90), move('b', SupplyItem.water, 20)], [
      donation('a', {SupplyItem.water: 5}),
    ]);

    test('a pledge within the need passes', () {
      expect(l.check('a', {SupplyItem.water: 5}), isEmpty);
    });

    test('too much is flagged, with the centre that is short', () {
      final o = l.check('a', {SupplyItem.water: 50}).single;
      expect(o.stillNeeded, 5);
      expect(o.extra, 45);
      expect(o.better?.id, 'b');
      expect(o.betterShort, 80);
    });

    test('an item the centre does not need at all is flagged', () {
      final o = l.check('a', {SupplyItem.blankets: 10}).single;
      expect(o.stillNeeded, 0);
      expect(o.extra, 10);
      expect(o.better, isNull);
    });
  });

  group('donations', () {
    test('status only moves forward', () {
      expect(canMoveDonation(DonationStatus.pledged, DonationStatus.inTransit), isTrue);
      expect(canMoveDonation(DonationStatus.pledged, DonationStatus.received), isTrue);
      expect(canMoveDonation(DonationStatus.inTransit, DonationStatus.received), isTrue);
      expect(canMoveDonation(DonationStatus.inTransit, DonationStatus.cancelled), isTrue);
      expect(canMoveDonation(DonationStatus.inTransit, DonationStatus.pledged), isFalse);
      expect(canMoveDonation(DonationStatus.received, DonationStatus.cancelled), isFalse);
      expect(canMoveDonation(DonationStatus.cancelled, DonationStatus.pledged), isFalse);
    });

    test('codes are six easy-to-read characters', () {
      final rnd = Random(1);
      for (var i = 0; i < 200; i++) {
        final c = newDonationCode(rnd);
        expect(c, matches(RegExp(r'^[A-HJ-KM-NP-Z2-9]{6}$')));
      }
      expect(normaliseCode(' k7p-4qx '), 'K7P4QX');
      expect(showCode('K7P4QX'), 'K7P 4QX');
    });

    test('a pledge goes through a QR code whole, with its centre', () {
      final c = centre('a', needed: {SupplyItem.water: 100});
      final d = donation('a', {SupplyItem.water: 40, SupplyItem.diapers: 6}, code: 'SR4QX9');
      final text = encodeBundle(Bundle(centres: [c], donations: [d]));
      final back = decodeBundle(text, receivedAt: now)!;
      expect(back.centres.single.needed, {SupplyItem.water: 100});
      final got = back.donations.single;
      expect(got.id, d.id);
      expect(got.code, 'SR4QX9');
      expect(got.items, {SupplyItem.water: 40, SupplyItem.diapers: 6});
      expect(got.status, DonationStatus.pledged);
    });
  });

  test('demo supplies hang together', () {
    final d = buildDemoSupplies(now);
    final ids = {for (final c in d.centres) c.id};
    expect(d.moves.every((m) => ids.contains(m.centreId)), isTrue);
    expect(d.donations.every((x) => ids.contains(x.centreId)), isTrue);
    expect({for (final x in d.donations) x.code}.length, d.donations.length);
    final l = Ledger.from(d.centres, d.moves, d.donations);
    for (final m in d.moves) {
      expect(l.onHand(m.centreId, m.item), greaterThanOrEqualTo(0));
    }
    expect(l.onHand('demo-centre-school', SupplyItem.water), 520);
    expect(l.onHand('demo-centre-mosque', SupplyItem.water), 20);
  });

  group('cover share', () {
    test('counts what is there and on the way, against the need', () {
      final a = centre('a', needed: {SupplyItem.water: 100});
      final l = Ledger.from([a], [move('a', SupplyItem.water, 40)], [
        donation('a', {SupplyItem.water: 20}),
      ]);
      expect(l.coverOf(a), closeTo(0.6, 1e-9));
    });

    test('spare stock of one item does not cover another', () {
      final a = centre('a', needed: {SupplyItem.water: 100, SupplyItem.rice: 100});
      final l = Ledger.from([a], [move('a', SupplyItem.water, 150)], []);
      expect(l.coverOf(a), closeTo(0.5, 1e-9));
    });

    test('a centre that needs nothing has no share', () {
      final a = centre('a');
      expect(Ledger.from([a], [move('a', SupplyItem.water, 10)], []).coverOf(a), isNull);
    });

    test('all centres together, weighted by need', () {
      final a = centre('a', needed: {SupplyItem.water: 100});
      final b = centre('b', needed: {SupplyItem.water: 300});
      final l = Ledger.from([a, b], [move('a', SupplyItem.water, 100), move('b', SupplyItem.water, 100)], []);
      expect(l.coverAll(), closeTo(0.5, 1e-9));
    });

    test('nothing needed anywhere: no share', () {
      expect(Ledger.from([centre('a')], [], []).coverAll(), isNull);
    });

    test('levels match the item levels', () {
      expect(coverLevel(0.49), Level.short);
      expect(coverLevel(0.99), Level.low);
      expect(coverLevel(1.0), Level.ok);
    });
  });
}
