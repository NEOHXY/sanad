import '../domain/bulletins.dart';
import 'seed.dart';

/// Demo keys. These seeds are public on purpose so that two phones with the
/// demo loaded trust the same crisis keys. Anyone with the app can sign for
/// the demo crises; real crises get fresh random keys.
final demoFloodRootSeed = List<int>.generate(32, (i) => (i * 37 + 11) & 0xff);
final demoFireRootSeed = List<int>.generate(32, (i) => (i * 53 + 5) & 0xff);
final _coordSeed = List<int>.generate(32, (i) => (i * 29 + 3) & 0xff);

/// A made-up forger who copies the village head's name with their own key.
final _fakeRootSeed = List<int>.generate(32, (i) => (i * 17 + 99) & 0xff);
final _fakeSeed = List<int>.generate(32, (i) => (i * 13 + 41) & 0xff);

const demoCoordName = 'Hamid B.';
const demoCoordOrg = 'Ketua Kampung Sungai Rimbun';

/// The fictional village head's coordinator key for the demo flood.
Future<SignKey> demoCoordinatorKey(DateTime now) async => SignKey(
  eventId: demoEventId,
  seed: b64(_coordSeed),
  cert: await issueCert(
    rootSeed: demoFloodRootSeed,
    eventId: demoEventId,
    name: demoCoordName,
    org: demoCoordOrg,
    publicKey: await publicKeyOf(_coordSeed),
    issuedAt: now.subtract(const Duration(hours: 6)),
    expiresAt: now.add(const Duration(days: 14)),
  ),
);

/// Fictional bulletins for both demo crises: verified ones, one fake that
/// copies the village head, and one that has expired.
Future<List<Bulletin>> buildDemoBulletins(DateTime now) async {
  final coord = await demoCoordinatorKey(now);
  final floodAdmin = SignKey(eventId: demoEventId, seed: b64(demoFloodRootSeed));
  final fireAdmin = SignKey(eventId: demoFireId, seed: b64(demoFireRootSeed));
  final fake = SignKey(
    eventId: demoEventId,
    seed: b64(_fakeSeed),
    cert: await issueCert(
      rootSeed: _fakeRootSeed,
      eventId: demoEventId,
      name: demoCoordName,
      org: demoCoordOrg,
      publicKey: await publicKeyOf(_fakeSeed),
      issuedAt: now.subtract(const Duration(hours: 6)),
      expiresAt: now.add(const Duration(days: 14)),
    ),
  );

  DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
  DateTime ahead(int minutes) => now.add(Duration(minutes: minutes));

  Future<Bulletin> b(SignKey k, String id, BulletinCategory c, String title, String body, String area, int agoMin, int expiresMin) => signBulletin(
    key: k,
    id: id,
    category: c,
    title: title,
    body: body,
    area: area,
    createdAt: ago(agoMin),
    expiresAt: expiresMin >= 0 ? ahead(expiresMin) : ago(-expiresMin),
    via: 'demo',
  );

  return [
    await b(
      coord,
      'demo-b-bridge',
      BulletinCategory.roadClosed,
      'Sungai Rimbun bridge closed',
      'Water is over the bridge. Use the hill road to the school.',
      'Sungai Rimbun bridge',
      50,
      11 * 60,
    ),
    await b(
      coord,
      'demo-b-river',
      BulletinCategory.waterLevel,
      'River above the danger mark',
      'Move cars and animals to high ground now.',
      'Riverside houses',
      120,
      4 * 60,
    ),
    await b(
      floodAdmin,
      'demo-b-food',
      BulletinCategory.aid,
      'Food packs at the mosque, 5 pm',
      'One pack per family. Bring a bag.',
      'Masjid Sungai Rimbun',
      70,
      8 * 60,
    ),
    await b(
      coord,
      'demo-b-hall',
      BulletinCategory.shelterOpen,
      'School hall open as a relief centre',
      'Bring ID cards and your medicines. Mats and water are ready.',
      'SK Sungai Rimbun hall',
      180,
      2 * 24 * 60,
    ),
    await b(
      fake,
      'demo-b-fake-cash',
      BulletinCategory.aid,
      'Flood cash for every family',
      'Send your IC number and bank account to claim the cash today.',
      'Sungai Rimbun',
      30,
      24 * 60,
    ),
    await b(
      coord,
      'demo-b-evacuate',
      BulletinCategory.evacuate,
      'Leave the riverside houses',
      'Go to the school hall now. Help the elderly first.',
      'Riverside houses',
      5 * 60,
      -60,
    ),
    await b(
      fireAdmin,
      'demo-b-fire-road',
      BulletinCategory.roadClosed,
      'Lorong Cempaka 3 closed',
      'Keep the road clear for fire engines.',
      'Lorong Cempaka 3',
      120,
      6 * 60,
    ),
    await b(
      fireAdmin,
      'demo-b-fire-surau',
      BulletinCategory.shelterOpen,
      'Surau hall open tonight',
      'For families from the burnt houses. Mats and food ready.',
      'Surau Taman Seri Cempaka',
      60,
      24 * 60,
    ),
  ];
}
