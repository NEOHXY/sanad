import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/data/demo_bulletins.dart';
import 'package:sanad/data/seed.dart';
import 'package:sanad/domain/bulletins.dart';
import 'package:sanad/domain/models.dart';

void main() {
  final now = DateTime(2026, 12, 16, 10);
  final rootSeed = List<int>.generate(32, (i) => i);
  final otherRootSeed = List<int>.generate(32, (i) => 255 - i);
  final coordSeed = List<int>.generate(32, (i) => (i * 3) & 0xff);
  late String root;
  late SignKey coord;

  Future<SignKey> coordKey({List<int>? signedBy, DateTime? expires, String eventId = 'e1'}) async => SignKey(
    eventId: eventId,
    seed: b64(coordSeed),
    cert: await issueCert(
      rootSeed: signedBy ?? rootSeed,
      eventId: eventId,
      name: 'Hamid B.',
      org: 'Ketua Kampung',
      publicKey: await publicKeyOf(coordSeed),
      issuedAt: now.subtract(const Duration(hours: 1)),
      expiresAt: expires ?? now.add(const Duration(days: 7)),
    ),
  );

  Future<Bulletin> post(SignKey k, {DateTime? at}) => signBulletin(
    key: k,
    id: 'b1',
    category: BulletinCategory.roadClosed,
    title: 'Bridge closed',
    body: 'Use the hill road.',
    area: 'Bridge',
    createdAt: at ?? now,
    expiresAt: now.add(const Duration(hours: 6)),
  );

  setUpAll(() async {
    root = await publicKeyOf(rootSeed);
    coord = await coordKey();
  });

  group('signature chain', () {
    test('a coordinator bulletin checks out and names the coordinator', () async {
      final t = await verifyBulletin(await post(coord), root, now);
      expect(t.check, Check.verified);
      expect(t.who, 'Ketua Kampung');
    });

    test('the event admin can sign directly', () async {
      final t = await verifyBulletin(await post(SignKey(eventId: 'e1', seed: b64(rootSeed))), root, now);
      expect(t.check, Check.verified);
      expect(t.byAdmin, isTrue);
    });

    test('a changed body fails', () async {
      final b = (await post(coord)).tamperedWith(body: 'Bridge is open.');
      expect((await verifyBulletin(b, root, now)).check, Check.badSignature);
    });

    test('a changed title fails', () async {
      final b = (await post(coord)).tamperedWith(title: 'Bridge open');
      expect((await verifyBulletin(b, root, now)).check, Check.badSignature);
    });

    test('a certificate from another crisis key fails', () async {
      final fake = await coordKey(signedBy: otherRootSeed);
      expect((await verifyBulletin(await post(fake), root, now)).check, Check.badCert);
    });

    test('a key with no certificate that is not the crisis key fails', () async {
      final b = await post(SignKey(eventId: 'e1', seed: b64(coordSeed)));
      expect((await verifyBulletin(b, root, now)).check, Check.badCert);
    });

    test('an expired certificate fails', () async {
      final old = await coordKey(expires: now.subtract(const Duration(minutes: 1)));
      final b = await post(old, at: now.subtract(const Duration(minutes: 30)));
      expect((await verifyBulletin(b, root, now)).check, Check.certExpired);
    });

    test('a bulletin signed after its certificate ran out fails', () async {
      final short = await coordKey(expires: now.add(const Duration(hours: 1)));
      final b = await post(short, at: now.add(const Duration(hours: 2)));
      expect((await verifyBulletin(b, root, now)).check, Check.certExpired);
    });

    test('a certificate for another crisis fails', () async {
      final other = await coordKey(eventId: 'e2');
      final b = await post(other);
      final moved = Bulletin.fromJson({...b.toWire(), 'eventId': 'e1'});
      expect((await verifyBulletin(moved, root, now)).check, Check.badCert);
    });

    test('with no crisis key nothing is verified', () async {
      expect((await verifyBulletin(await post(coord), null, now)).check, Check.noKey);
    });

    test('a fingerprint is three groups of four', () async {
      expect(await fingerprint(root), matches(RegExp(r'^[0-9A-F]{4} [0-9A-F]{4} [0-9A-F]{4}$')));
    });
  });

  group('QR bundles', () {
    final event = CrisisEvent(id: 'e1', name: 'Test flood', type: CrisisType.flood, area: 'Test', lat: 2.2, lng: 102.2, startedAt: now);

    test('a bulletin survives the trip and still checks out', () async {
      final b = await post(coord);
      final text = encodeBundle(Bundle(events: [event.withRootKey(root)], bulletins: [b]));
      expect(text, startsWith(bundlePrefix));
      final back = decodeBundle(text, receivedAt: now)!;
      expect(back.events.single.rootKey, root);
      expect((await verifyBulletin(back.bulletins.single, back.events.single.rootKey, now)).check, Check.verified);
    });

    test('a coordinator key survives the trip', () async {
      final back = decodeBundle(encodeBundle(Bundle(key: coord)), receivedAt: now)!;
      expect(back.key!.cert!.name, 'Hamid B.');
      expect((await verifyBulletin(await post(back.key!), root, now)).check, Check.verified);
    });

    test('other text is not a bundle', () {
      expect(decodeBundle('hello', receivedAt: now), isNull);
      expect(decodeBundle('${bundlePrefix}not-gzip', receivedAt: now), isNull);
    });

    test('many bulletins split over codes that each stand alone', () async {
      final list = [
        for (var i = 0; i < 8; i++)
          await signBulletin(
            key: coord,
            id: 'b$i',
            category: BulletinCategory.warning,
            title: 'Warning $i',
            body: 'Body text number $i, long enough to take some room in the code.',
            area: 'Area $i',
            createdAt: now,
            expiresAt: now.add(const Duration(hours: 3)),
          ),
      ];
      final frames = packFrames(event, list, maxChars: 900);
      expect(frames.length, greaterThan(1));
      final ids = <String>{};
      for (final f in frames) {
        expect(f.length, lessThanOrEqualTo(900));
        final back = decodeBundle(f, receivedAt: now)!;
        expect(back.events.single.id, 'e1');
        ids.addAll(back.bulletins.map((b) => b.id));
      }
      expect(ids.length, 8);
    });
  });

  group('demo bulletins', () {
    test('the copied village head fails, the rest check out, one has expired', () async {
      final roots = {demoEventId: await publicKeyOf(demoFloodRootSeed), demoFireId: await publicKeyOf(demoFireRootSeed)};
      final list = await buildDemoBulletins(now);
      final results = {for (final b in list) b.id: await verifyBulletin(b, roots[b.eventId], now)};
      expect(results['demo-b-fake-cash']!.ok, isFalse);
      expect(results.entries.where((e) => e.key != 'demo-b-fake-cash').every((e) => e.value.ok), isTrue);
      expect(list.where((b) => b.isExpired(now)).map((b) => b.id), ['demo-b-evacuate']);
      expect(list.every((b) => !b.body.contains(RegExp(r'\d{3}-?\d{3,4}'))), isTrue, reason: 'no phone numbers');
    });
  });
}
