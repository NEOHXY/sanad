import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/data/seed.dart';
import 'package:sanad/domain/models.dart';
import 'package:sanad/domain/rules.dart';

final now = DateTime(2026, 12, 16, 12);

Need need({
  String id = 'n1',
  NeedCategory category = NeedCategory.food,
  int people = 1,
  Set<NeedFlag> flags = const {},
  double lat = 2.24,
  double lng = 102.27,
  NeedStatus status = NeedStatus.open,
  Duration age = Duration.zero,
  String by = 'poster',
  String? claimedBy,
  List<StatusStep> history = const [],
}) => Need(
  id: id,
  eventId: 'e1',
  category: category,
  people: people,
  flags: flags,
  lat: lat,
  lng: lng,
  note: '',
  phone: null,
  status: status,
  createdById: by,
  createdByName: by,
  claimedById: claimedBy,
  claimedByName: claimedBy,
  createdAt: now.subtract(age),
  updatedAt: now.subtract(age),
  version: 1,
  history: history,
);

Offer offer({
  String id = 'o1',
  Set<Capability> caps = const {Capability.boat},
  double lat = 2.24,
  double lng = 102.27,
  double radiusKm = 5,
  Duration left = const Duration(hours: 3),
  String user = 'v1',
}) => Offer(
  id: id,
  eventId: 'e1',
  userId: user,
  name: user,
  capabilities: caps,
  radiusKm: radiusKm,
  availableUntil: now.add(left),
  lat: lat,
  lng: lng,
  note: '',
  phone: null,
  createdAt: now,
  updatedAt: now,
  version: 1,
);

void main() {
  group('distance', () {
    test('one degree of latitude is about 111 km', () {
      expect(distanceKm(0, 0, 1, 0), closeTo(111.2, 0.5));
    });
    test('labels', () {
      expect(distanceLabel(0.347), '350 m');
      expect(distanceLabel(2.43), '2.4 km');
      expect(distanceLabel(12.6), '13 km');
    });
    test('public rounding moves a point by at most about 160 m', () {
      final (lat, lng) = roundForPublic(2.24137, 102.27191);
      expect(distanceKm(2.24137, 102.27191, lat, lng), lessThan(0.16));
    });
  });

  group('urgency', () {
    test('rescue with an elderly person is critical', () {
      final s = urgencyScore(need(category: NeedCategory.rescue, people: 2, flags: {NeedFlag.elderly}), now);
      expect(urgencyOf(s), Urgency.critical);
    });
    test('plain food request is normal', () {
      expect(urgencyOf(urgencyScore(need(), now)), Urgency.normal);
    });
    test('waiting raises the score, capped at +10', () {
      final fresh = urgencyScore(need(), now);
      expect(urgencyScore(need(age: const Duration(minutes: 60)), now), fresh + 4);
      expect(urgencyScore(need(age: const Duration(hours: 10)), now), fresh + 10);
    });
    test('rescue alone is urgent, not critical', () {
      expect(urgencyOf(urgencyScore(need(category: NeedCategory.rescue), now)), Urgency.urgent);
    });
    test('the demo board is not all critical', () {
      final d = buildDemo(now);
      final open = d.needs.where((n) => n.status == NeedStatus.open);
      final critical = open.where((n) => urgencyOf(urgencyScore(n, now)) == Urgency.critical);
      expect(critical.length, lessThan(open.length ~/ 3));
      final normal = open.where((n) => urgencyOf(urgencyScore(n, now)) == Urgency.normal);
      expect(normal, isNotEmpty);
    });
    test('closed needs do not age', () {
      final a = urgencyScore(need(status: NeedStatus.done), now);
      final b = urgencyScore(need(status: NeedStatus.done, age: const Duration(hours: 5)), now);
      expect(a, b);
    });
    test('sort: open first, then most urgent, then nearest', () {
      final list = sortNeeds(
        [
          need(id: 'claimed', category: NeedCategory.rescue, status: NeedStatus.claimed),
          need(id: 'food-far', lat: 2.30),
          need(id: 'food-near'),
          need(id: 'rescue', category: NeedCategory.rescue),
          need(id: 'done', category: NeedCategory.rescue, status: NeedStatus.done),
        ],
        lat: 2.24,
        lng: 102.27,
        now: now,
      );
      expect(list.map((n) => n.id), ['rescue', 'food-near', 'food-far', 'claimed', 'done']);
    });
  });

  group('status', () {
    test('moves forward only, release goes back to open', () {
      expect(canMove(NeedStatus.open, NeedStatus.claimed), isTrue);
      expect(canMove(NeedStatus.claimed, NeedStatus.onTheWay), isTrue);
      expect(canMove(NeedStatus.onTheWay, NeedStatus.done), isTrue);
      expect(canMove(NeedStatus.claimed, NeedStatus.open), isTrue);
      expect(canMove(NeedStatus.done, NeedStatus.open), isFalse);
      expect(canMove(NeedStatus.cancelled, NeedStatus.claimed), isFalse);
      expect(canMove(NeedStatus.open, NeedStatus.onTheWay), isFalse);
    });
  });

  group('matching', () {
    test('only volunteers with a fitting skill, free, and in range', () {
      final n = need(category: NeedCategory.rescue);
      final m = matchVolunteers(n, [
        offer(id: 'boat', user: 'a'),
        offer(id: 'cook', user: 'b', caps: {Capability.cook}),
        offer(id: 'gone', user: 'c', left: const Duration(hours: -1)),
        offer(id: 'far', user: 'd', lat: 2.40, radiusKm: 5),
      ], now);
      expect(m.map((x) => x.offer.id), ['boat']);
    });
    test('nearer and less busy volunteers rank higher; at most 3', () {
      final n = need(category: NeedCategory.rescue);
      final m = matchVolunteers(
        n,
        [
          offer(id: 'far', user: 'a', lat: 2.26),
          offer(id: 'near', user: 'b', lat: 2.241),
          offer(id: 'busy', user: 'c', lat: 2.2405),
          offer(id: 'mid', user: 'd', lat: 2.25),
        ],
        now,
        busy: {'c': 2},
      );
      expect(m.map((x) => x.offer.id), ['near', 'mid', 'far']);
    });
    test('a poster is not matched to their own need', () {
      expect(matchVolunteers(need(category: NeedCategory.rescue, by: 'a'), [offer(user: 'a')], now), isEmpty);
    });
    test('needs for an offer: open, in range, fitting', () {
      final list = needsForOffer(offer(caps: {Capability.medic}), [
        need(id: 'med', category: NeedCategory.medical),
        need(id: 'food', category: NeedCategory.food),
        need(id: 'med-taken', category: NeedCategory.medical, status: NeedStatus.claimed),
        need(id: 'med-far', category: NeedCategory.medical, lat: 2.40),
      ], now);
      expect(list.map((n) => n.id), ['med']);
    });
  });

  group('duplicates', () {
    List<Need> check(Need existing, {double lat = 2.24, NeedCategory c = NeedCategory.food}) =>
        possibleDuplicates(eventId: 'e1', category: c, lat: lat, lng: 102.27, existing: [existing], now: now);

    test('same kind within 50 m in the last 2 h is flagged', () {
      expect(check(need(lat: 2.2403)), hasLength(1));
    });
    test('farther than 50 m is not', () {
      expect(check(need(lat: 2.2410)), isEmpty);
    });
    test('another kind is not', () {
      expect(check(need(), c: NeedCategory.water), isEmpty);
    });
    test('older than 2 h, or closed, is not', () {
      expect(check(need(age: const Duration(hours: 3))), isEmpty);
      expect(check(need(status: NeedStatus.done)), isEmpty);
    });
  });

  group('demo data', () {
    test('is the planned size, fictional, and round-trips through JSON', () {
      final d = buildDemo(now);
      expect(d.needs, hasLength(40));
      expect(d.offers, hasLength(15));
      expect(d.event.demo, isTrue);
      expect(d.needs.every((n) => n.phone == null), isTrue);
      final back = Need.fromJson(d.needs.first.toJson());
      expect(back.toJson(), d.needs.first.toJson());
      final o = Offer.fromJson(d.offers.first.toJson());
      expect(o.toJson(), d.offers.first.toJson());
    });
    test('history never lies in the future', () {
      final d = buildDemo(now);
      for (final n in d.needs) {
        for (final h in n.history) {
          expect(h.at.isAfter(now), isFalse);
        }
      }
    });
  });
  group('crisis types', () {
    test('every kind of need has a weight and skills that can meet it', () {
      for (final c in NeedCategory.values) {
        expect(categoryWeight[c], isNotNull, reason: c.name);
        expect(helpsWith[c], isNotEmpty, reason: c.name);
      }
    });
    test('every skill helps with at least one kind of need', () {
      for (final cap in Capability.values) {
        expect(helpsWith.values.any((s) => s.contains(cap)), isTrue, reason: cap.name);
      }
    });
    test('the form lists likely needs first, and every kind once', () {
      final list = NeedCategory.orderedFor(CrisisType.missing);
      expect(list.first, NeedCategory.search);
      expect(list.toSet(), NeedCategory.values.toSet());
      expect(list, hasLength(NeedCategory.values.length));
      expect(NeedCategory.orderedFor(null), NeedCategory.values);
    });
    test('every group of situation has at least one crisis type', () {
      expect({for (final t in CrisisType.values) t.group}, CrisisGroup.values.toSet());
    });
    test('a new crisis type is saved and read back; an unknown one becomes Other', () {
      final e = CrisisEvent(id: 'e', name: 'x', type: CrisisType.missing, area: '', lat: 0, lng: 0, startedAt: now);
      expect(CrisisEvent.fromJson(e.toJson()).type, CrisisType.missing);
      expect(CrisisEvent.fromJson({...e.toJson(), 'type': 'volcano'}).type, CrisisType.other);
    });
    test('a missing person search is matched to a volunteer with a car', () {
      final n = need(category: NeedCategory.search);
      expect(
        matchVolunteers(n, [
          offer(caps: {Capability.driver}),
        ], now),
        hasLength(1),
      );
      expect(urgencyOf(urgencyScore(n, now)), Urgency.urgent);
    });
  });
  group('fire demo', () {
    test('is a small, fictional, separate crisis with no phone numbers', () {
      final d = buildFireDemo(now);
      expect(d.event.demo, isTrue);
      expect(d.event.type, CrisisType.fire);
      expect(d.event.id, isNot(buildDemo(now).event.id));
      expect(d.needs, hasLength(6));
      expect(d.needs.every((n) => n.eventId == d.event.id && n.phone == null), isTrue);
      expect(d.offers.every((o) => o.eventId == d.event.id && o.phone == null), isTrue);
      expect(d.needs.every((n) => !n.createdAt.isAfter(now)), isTrue);
    });
    test('its needs have helpers who fit', () {
      final d = buildFireDemo(now);
      for (final n in d.needs) {
        expect(matchVolunteers(n, d.offers, now), isNotEmpty, reason: n.category.name);
      }
    });
  });

  group('Help card row', () {
    test('mine first, no repeats, open only, filter kept, at most five', () {
      final mine = [need(id: 'm1'), need(id: 'a')];
      final sorted = [need(id: 'a'), need(id: 'b'), need(id: 'c', status: NeedStatus.done), need(id: 'd'), for (var i = 0; i < 5; i++) need(id: 'x$i')];
      final got = stripNeeds(mine: mine, sorted: sorted, shows: (n) => n.id != 'd');
      expect(got.map((n) => n.id), ['m1', 'a', 'b', 'x0', 'x1']);
    });

    test('nothing in, nothing out', () {
      expect(stripNeeds(mine: const [], sorted: const [], shows: (_) => true), isEmpty);
    });

    test('free helpers are on no request now', () {
      final offers = [offer(user: 'u1'), offer(id: 'o2', user: 'u2'), offer(id: 'o3', user: 'u3')];
      expect(freeHelpers(offers, {'u1': 1, 'u2': 0}), 2);
    });
  });

  group('my counts', () {
    test('posted counts what I made; helped counts what I took and finished', () {
      final needs = [
        need(id: 'a', by: 'me'),
        need(id: 'b', by: 'me'),
        need(id: 'c').copyWith(claimedById: () => 'me', status: NeedStatus.done),
        need(id: 'd').copyWith(claimedById: () => 'me', status: NeedStatus.onTheWay),
        need(id: 'e').copyWith(claimedById: () => 'someone', status: NeedStatus.done),
      ];
      expect(myCounts(needs, 'me'), (posted: 2, helped: 1));
    });

    test('no profile yet: zeros', () {
      expect(myCounts([need(by: 'me')], null), (posted: 0, helped: 0));
    });
  });

  group('my history', () {
    test('lists what I asked, took, offered and called, newest first', () {
      final took = now.subtract(const Duration(minutes: 30));
      final items = myHistory(
        needs: [
          need(id: 'mine', by: 'me', age: const Duration(hours: 2)),
          need(
            id: 'took',
            by: 'other',
            age: const Duration(hours: 3),
            status: NeedStatus.claimed,
            claimedBy: 'me',
            history: [StatusStep(status: NeedStatus.claimed, byId: 'me', byName: 'me', at: took)],
          ),
          need(id: 'not mine', by: 'other'),
        ],
        offers: [
          offer(id: 'boat', user: 'me'),
          offer(id: 'theirs', user: 'other'),
        ],
        calls: [CallLog(id: 'c1', service: EmergencyService.ambulance, at: now.subtract(const Duration(hours: 1)))],
        meId: 'me',
      );
      expect(items.map((i) => (i.kind, i.id)), [
        (HistoryKind.offered, 'boat'),
        (HistoryKind.helped, 'took'),
        (HistoryKind.called, 'c1'),
        (HistoryKind.asked, 'mine'),
      ]);
      expect(items[1].at, took, reason: 'help is dated when I took it');
    });

    test('with no profile, only calls show', () {
      final items = myHistory(
        needs: [need(by: 'me')],
        offers: const [],
        calls: [CallLog(id: 'c1', service: EmergencyService.general, at: now)],
        meId: null,
      );
      expect(items.single.kind, HistoryKind.called);
    });
  });

  group('on the way', () {
    Need going(DateTime? eta) => need(status: NeedStatus.onTheWay, claimedBy: 'me').copyWith(etaAt: () => eta);

    test('counts the minutes left, rounding up', () {
      expect(etaMinutesLeft(going(now.add(const Duration(minutes: 19, seconds: 10))), now), 20);
      expect(etaMinutesLeft(going(now.add(const Duration(seconds: 1))), now), 1);
    });

    test('says 0 once the time has passed', () {
      expect(etaMinutesLeft(going(now.subtract(const Duration(minutes: 5))), now), 0);
    });

    test('is null with no time, or when not on the way', () {
      expect(etaMinutesLeft(going(null), now), isNull);
      expect(etaMinutesLeft(need(status: NeedStatus.done).copyWith(etaAt: () => now.add(const Duration(minutes: 9))), now), isNull);
    });

    test('the time travels with the request, and old requests have none', () {
      final n = going(now.add(const Duration(minutes: 30)));
      expect(Need.fromJson(n.toJson()).etaAt, n.etaAt);
      expect(Need.fromJson(need().toJson()).etaAt, isNull);
      expect(need().toJson().containsKey('etaAt'), isFalse);
    });
  });
}
