import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/data/seed.dart';
import 'package:sanad/domain/bulletins.dart';
import 'package:sanad/domain/models.dart';
import 'package:sanad/domain/rules.dart';

void main() {
  final now = DateTime(2026, 12, 19, 10);

  group('the Help board by QR', () {
    final demo = buildDemo(now);

    test('every request and helper comes back whole, from codes that stand alone', () {
      final frames = packBoard(demo.event, demo.needs, demo.offers);
      expect(frames.length, greaterThan(1));
      final needs = <String, Need>{};
      final offers = <String, Offer>{};
      for (final f in frames) {
        expect(f.length, lessThanOrEqualTo(1100));
        final b = decodeBundle(f, receivedAt: now)!;
        expect(b.events.single.id, demo.event.id, reason: 'each code carries the crisis');
        for (final n in b.needs) {
          needs[n.id] = n;
        }
        for (final o in b.offers) {
          offers[o.id] = o;
        }
      }
      expect(needs.keys.toSet(), demo.needs.map((n) => n.id).toSet());
      expect(offers.keys.toSet(), demo.offers.map((o) => o.id).toSet());
      for (final n in demo.needs) {
        expect(needs[n.id]!.toJson(), n.toJson());
      }
      for (final o in demo.offers) {
        expect(offers[o.id]!.toJson(), o.toJson());
      }
    });

    test('an empty board is one code with only the crisis', () {
      final frames = packBoard(demo.event, const [], const []);
      expect(frames.length, 1);
      final b = decodeBundle(frames.single, receivedAt: now)!;
      expect(b.needs, isEmpty);
      expect(b.offers, isEmpty);
      expect(b.events.single.id, demo.event.id);
    });

    test('older codes without a board still read', () {
      final old = encodeBundle(Bundle(events: [demo.event]));
      final b = decodeBundle(old, receivedAt: now)!;
      expect(b.needs, isEmpty);
      expect(b.offers, isEmpty);
    });
  });

  group('the same request on two phones', () {
    bool over(int v, int m, int oldV, int oldM) => takesOver(
      version: v,
      updatedAt: now.add(Duration(minutes: m)),
      oldVersion: oldV,
      oldUpdatedAt: now.add(Duration(minutes: oldM)),
    );

    test('the copy with more steps wins', () {
      expect(over(3, 0, 2, 5), isTrue);
      expect(over(2, 5, 3, 0), isFalse);
    });

    test('on a tie, the first to claim keeps it, on both phones', () {
      // Aisyah claimed at 10:00 on her phone, Hamid at 10:05 on his.
      final aisyahWins = over(2, 0, 2, 5);
      final hamidWins = over(2, 5, 2, 0);
      expect(aisyahWins, isTrue, reason: "Hamid's phone takes Aisyah's claim");
      expect(hamidWins, isFalse, reason: "Aisyah's phone keeps her claim");
    });

    test('the same copy again changes nothing', () {
      expect(over(2, 0, 2, 0), isFalse);
    });
  });
}
