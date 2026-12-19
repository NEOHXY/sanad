import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';

import 'models.dart';
import 'supplies.dart';

/// Verified Bulletins: short official updates signed with Ed25519.
///
/// The chain, like a sanad of narrators:
///   bulletin  --signed by-->  coordinator key
///   coordinator certificate  --signed by-->  crisis key (the event admin)
/// Every phone that has the crisis carries the crisis public key, so it checks
/// the whole chain with no internet. The event admin can also sign a bulletin
/// directly, which makes a chain of one.

enum BulletinCategory {
  roadClosed('Road closed', Icons.remove_road_rounded),
  evacuate('Evacuate', Icons.directions_run_rounded),
  shelterOpen('Shelter open', Icons.night_shelter_rounded),
  waterLevel('Water level', Icons.water_rounded),
  aid('Aid', Icons.inventory_2_rounded),
  warning('Warning', Icons.warning_amber_rounded),
  other('Notice', Icons.campaign_rounded);

  const BulletinCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  static BulletinCategory byName(String name) => values.firstWhere((c) => c.name == name, orElse: () => other);
}

DateTime _time(Object? ms) => DateTime.fromMillisecondsSinceEpoch((ms as num?)?.toInt() ?? 0);

// ------------------------------------------------------------ keys and bytes

final _ed = Ed25519();

/// Base64url without padding: safe in QR codes, links and SMS.
String b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');
List<int> unb64(String s) => base64Url.decode(base64Url.normalize(s));

/// 32 random bytes: the private seed of a new key.
List<int> newSeed() {
  final r = Random.secure();
  return List<int>.generate(32, (_) => r.nextInt(256));
}

Future<String> publicKeyOf(List<int> seed) async {
  final kp = await _ed.newKeyPairFromSeed(seed);
  final pk = await kp.extractPublicKey();
  return b64(pk.bytes);
}

Future<String> signBytes(List<int> seed, List<int> message) async {
  final kp = await _ed.newKeyPairFromSeed(seed);
  final sig = await _ed.sign(message, keyPair: kp);
  return b64(sig.bytes);
}

Future<bool> verifyBytes(String publicKey, List<int> message, String signature) async {
  try {
    final pk = SimplePublicKey(unb64(publicKey), type: KeyPairType.ed25519);
    return await _ed.verify(message, signature: Signature(unb64(signature), publicKey: pk));
  } catch (_) {
    return false;
  }
}

/// A short, readable form of a public key ("4F2A 9C1B 7D3E"), so people can
/// compare a crisis key with the one the organiser posted.
Future<String> fingerprint(String publicKey) async {
  final h = await Sha256().hash(unb64(publicKey));
  final hex = [for (final b in h.bytes.take(6)) b.toRadixString(16).padLeft(2, '0')].join().toUpperCase();
  return '${hex.substring(0, 4)} ${hex.substring(4, 8)} ${hex.substring(8, 12)}';
}

// ------------------------------------------------------------ certificate

/// The crisis key's promise that [publicKey] belongs to [name] of [org] for
/// one crisis, until [expiresAt].
class Cert {
  final String eventId;
  final String name;
  final String org;
  final String publicKey;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String signature;

  const Cert({
    required this.eventId,
    required this.name,
    required this.org,
    required this.publicKey,
    required this.issuedAt,
    required this.expiresAt,
    required this.signature,
  });

  /// The exact bytes the crisis key signs.
  static List<int> messageFor(String eventId, String name, String org, String publicKey, DateTime issuedAt, DateTime expiresAt) =>
      utf8.encode(jsonEncode(['sanad-cert/1', eventId, name, org, publicKey, issuedAt.millisecondsSinceEpoch, expiresAt.millisecondsSinceEpoch]));

  List<int> get message => messageFor(eventId, name, org, publicKey, issuedAt, expiresAt);

  Map<String, Object?> toJson() => {
    'eventId': eventId,
    'name': name,
    'org': org,
    'key': publicKey,
    'issuedAt': issuedAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
    'sig': signature,
  };

  factory Cert.fromJson(Map<String, Object?> j) => Cert(
    eventId: j['eventId'] as String? ?? '',
    name: j['name'] as String? ?? '',
    org: j['org'] as String? ?? '',
    publicKey: j['key'] as String? ?? '',
    issuedAt: _time(j['issuedAt']),
    expiresAt: _time(j['expiresAt']),
    signature: j['sig'] as String? ?? '',
  );
}

Future<Cert> issueCert({
  required List<int> rootSeed,
  required String eventId,
  required String name,
  required String org,
  required String publicKey,
  required DateTime issuedAt,
  required DateTime expiresAt,
}) async {
  final sig = await signBytes(rootSeed, Cert.messageFor(eventId, name, org, publicKey, issuedAt, expiresAt));
  return Cert(eventId: eventId, name: name, org: org, publicKey: publicKey, issuedAt: issuedAt, expiresAt: expiresAt, signature: sig);
}

/// A key this phone can sign with, for one crisis. With no [cert] it is the
/// crisis key itself (this phone made the crisis); with a cert it is a
/// coordinator key.
class SignKey {
  final String eventId;
  final String seed;
  final Cert? cert;

  const SignKey({required this.eventId, required this.seed, this.cert});

  bool get isAdmin => cert == null;

  Map<String, Object?> toJson() => {'eventId': eventId, 'seed': seed, 'cert': cert?.toJson()};

  factory SignKey.fromJson(Map<String, Object?> j) => SignKey(
    eventId: j['eventId'] as String? ?? '',
    seed: j['seed'] as String? ?? '',
    cert: j['cert'] == null ? null : Cert.fromJson((j['cert'] as Map).cast<String, Object?>()),
  );
}

// ------------------------------------------------------------ bulletin

/// One official update. Never changed after signing; a newer one can replace
/// it through [supersedes].
class Bulletin {
  final String id;
  final String eventId;

  /// Kept as sent, so a category this version doesn't know still checks.
  final String categoryName;
  final String title;
  final String body;
  final String area;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String? supersedes;

  /// The coordinator's certificate; null when the crisis key signed directly.
  final Cert? cert;

  /// The public key that made [signature].
  final String signerKey;
  final String signature;

  // Kept on this phone only: never signed, never shared.
  final DateTime receivedAt;
  final String via;

  const Bulletin({
    required this.id,
    required this.eventId,
    required this.categoryName,
    required this.title,
    required this.body,
    required this.area,
    required this.createdAt,
    required this.expiresAt,
    required this.supersedes,
    required this.cert,
    required this.signerKey,
    required this.signature,
    required this.receivedAt,
    required this.via,
  });

  BulletinCategory get category => BulletinCategory.byName(categoryName);

  bool isExpired(DateTime now) => !expiresAt.isAfter(now);

  static List<int> messageFor({
    required String id,
    required String eventId,
    required String category,
    required String title,
    required String body,
    required String area,
    required DateTime createdAt,
    required DateTime expiresAt,
    required String? supersedes,
    required String signerKey,
  }) => utf8.encode(
    jsonEncode([
      'sanad-bulletin/1',
      id,
      eventId,
      category,
      title,
      body,
      area,
      createdAt.millisecondsSinceEpoch,
      expiresAt.millisecondsSinceEpoch,
      supersedes ?? '',
      signerKey,
    ]),
  );

  /// The exact bytes the signer signs.
  List<int> get message => messageFor(
    id: id,
    eventId: eventId,
    category: categoryName,
    title: title,
    body: body,
    area: area,
    createdAt: createdAt,
    expiresAt: expiresAt,
    supersedes: supersedes,
    signerKey: signerKey,
  );

  /// What travels between phones.
  Map<String, Object?> toWire() => {
    'id': id,
    'eventId': eventId,
    'category': categoryName,
    'title': title,
    'body': body,
    'area': area,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
    if (supersedes != null) 'supersedes': supersedes,
    if (cert != null) 'cert': cert!.toJson(),
    'signer': signerKey,
    'sig': signature,
  };

  Map<String, Object?> toJson() => {...toWire(), 'receivedAt': receivedAt.millisecondsSinceEpoch, 'via': via};

  factory Bulletin.fromJson(Map<String, Object?> j, {DateTime? receivedAt, String? via}) => Bulletin(
    id: j['id'] as String,
    eventId: j['eventId'] as String? ?? '',
    categoryName: j['category'] as String? ?? 'other',
    title: j['title'] as String? ?? '',
    body: j['body'] as String? ?? '',
    area: j['area'] as String? ?? '',
    createdAt: _time(j['createdAt']),
    expiresAt: _time(j['expiresAt']),
    supersedes: j['supersedes'] as String?,
    cert: j['cert'] == null ? null : Cert.fromJson((j['cert'] as Map).cast<String, Object?>()),
    signerKey: j['signer'] as String? ?? '',
    signature: j['sig'] as String? ?? '',
    receivedAt: receivedAt ?? _time(j['receivedAt']),
    via: via ?? j['via'] as String? ?? 'qr',
  );

  /// A copy with a changed body and the old signature: what a forger gets.
  /// Used by tests and the demo's fake bulletin.
  Bulletin tamperedWith({String? title, String? body}) => Bulletin(
    id: id,
    eventId: eventId,
    categoryName: categoryName,
    title: title ?? this.title,
    body: body ?? this.body,
    area: area,
    createdAt: createdAt,
    expiresAt: expiresAt,
    supersedes: supersedes,
    cert: cert,
    signerKey: signerKey,
    signature: signature,
    receivedAt: receivedAt,
    via: via,
  );
}

Future<Bulletin> signBulletin({
  required SignKey key,
  required String id,
  required BulletinCategory category,
  required String title,
  required String body,
  required String area,
  required DateTime createdAt,
  required DateTime expiresAt,
  String? supersedes,
  String via = 'me',
}) async {
  final seed = unb64(key.seed);
  final signer = await publicKeyOf(seed);
  final msg = Bulletin.messageFor(
    id: id,
    eventId: key.eventId,
    category: category.name,
    title: title,
    body: body,
    area: area,
    createdAt: createdAt,
    expiresAt: expiresAt,
    supersedes: supersedes,
    signerKey: signer,
  );
  return Bulletin(
    id: id,
    eventId: key.eventId,
    categoryName: category.name,
    title: title,
    body: body,
    area: area,
    createdAt: createdAt,
    expiresAt: expiresAt,
    supersedes: supersedes,
    cert: key.cert,
    signerKey: signer,
    signature: await signBytes(seed, msg),
    receivedAt: createdAt,
    via: via,
  );
}

// ------------------------------------------------------------ checking

enum Check {
  verified('Verified'),
  noKey('This phone has no key for this crisis'),
  badCert('Coordinator not certified for this crisis'),
  certExpired('Coordinator certificate expired'),
  badSignature('Text changed or wrong signature');

  const Check(this.reason);
  final String reason;
}

class Trust {
  final Check check;

  /// Who signed, when the chain holds: a coordinator's name and group, or
  /// the event admin.
  final String? name;
  final String? org;
  final bool byAdmin;

  const Trust(this.check, {this.name, this.org, this.byAdmin = false});

  bool get ok => check == Check.verified;

  /// Shown on the badge: "Ketua Kampung Sungai Rimbun", or "Event admin".
  String get who => byAdmin ? 'Event admin' : (org?.isNotEmpty == true ? org! : name ?? '');
}

/// A certificate is accepted a little before its start time, for clocks
/// that are slightly off.
const _skew = Duration(minutes: 10);

/// Checks the whole chain against [rootKey], the crisis public key.
Future<Trust> verifyBulletin(Bulletin b, String? rootKey, DateTime now) async {
  if (rootKey == null || rootKey.isEmpty) return const Trust(Check.noKey);
  final c = b.cert;
  if (c == null) {
    // Signed by the crisis key itself.
    if (b.signerKey != rootKey) return const Trust(Check.badCert);
    final ok = await verifyBytes(rootKey, b.message, b.signature);
    return ok ? const Trust(Check.verified, byAdmin: true) : const Trust(Check.badSignature);
  }
  if (c.eventId != b.eventId || c.publicKey != b.signerKey) return const Trust(Check.badCert);
  if (!await verifyBytes(rootKey, c.message, c.signature)) return const Trust(Check.badCert);
  if (!c.expiresAt.isAfter(now)) return const Trust(Check.certExpired);
  // Signed while the certificate was valid.
  if (b.createdAt.isBefore(c.issuedAt.subtract(_skew)) || b.createdAt.isAfter(c.expiresAt)) return const Trust(Check.certExpired);
  if (!await verifyBytes(c.publicKey, b.message, b.signature)) return const Trust(Check.badSignature);
  return Trust(Check.verified, name: c.name, org: c.org);
}

// ------------------------------------------------------------ QR bundles

const bundlePrefix = 'SANAD1:';

/// What one QR code carries: crises (with their keys), bulletins,
/// sometimes a coordinator key being handed over, pledges of supplies with
/// the centre they go to, and the Help board's requests and helper offers.
class Bundle {
  final List<CrisisEvent> events;
  final List<Bulletin> bulletins;
  final SignKey? key;
  final List<Centre> centres;
  final List<Donation> donations;
  final List<Need> needs;
  final List<Offer> offers;

  const Bundle({
    this.events = const [],
    this.bulletins = const [],
    this.key,
    this.centres = const [],
    this.donations = const [],
    this.needs = const [],
    this.offers = const [],
  });

  Map<String, Object?> toJson() => {
    if (events.isNotEmpty) 'events': [for (final e in events) e.toJson()],
    if (bulletins.isNotEmpty) 'bulletins': [for (final b in bulletins) b.toWire()],
    if (key != null) 'key': key!.toJson(),
    if (centres.isNotEmpty) 'centres': [for (final c in centres) c.toJson()],
    if (donations.isNotEmpty) 'donations': [for (final d in donations) d.toJson()],
    if (needs.isNotEmpty) 'needs': [for (final n in needs) n.toJson()],
    if (offers.isNotEmpty) 'offers': [for (final o in offers) o.toJson()],
  };
}

/// "SANAD1:" + base64url(gzip(json)).
String encodeBundle(Bundle b) => bundlePrefix + b64(gzip.encode(utf8.encode(jsonEncode(b.toJson()))));

/// Null when the text is not a Sanad code or is damaged.
Bundle? decodeBundle(String text, {required DateTime receivedAt}) {
  final s = text.trim();
  if (!s.startsWith(bundlePrefix)) return null;
  try {
    final j = (jsonDecode(utf8.decode(gzip.decode(unb64(s.substring(bundlePrefix.length))))) as Map).cast<String, Object?>();
    Map<String, Object?> m(Object? x) => (x as Map).cast<String, Object?>();
    return Bundle(
      events: [for (final e in (j['events'] as List? ?? const [])) CrisisEvent.fromJson(m(e))],
      bulletins: [for (final b in (j['bulletins'] as List? ?? const [])) Bulletin.fromJson(m(b), receivedAt: receivedAt, via: 'qr')],
      key: j['key'] == null ? null : SignKey.fromJson(m(j['key'])),
      centres: [for (final c in (j['centres'] as List? ?? const [])) Centre.fromJson(m(c))],
      donations: [for (final d in (j['donations'] as List? ?? const [])) Donation.fromJson(m(d))],
      needs: [for (final n in (j['needs'] as List? ?? const [])) Need.fromJson(m(n))],
      offers: [for (final o in (j['offers'] as List? ?? const [])) Offer.fromJson(m(o))],
    );
  } catch (_) {
    return null;
  }
}

/// Splits bulletins over as many QR codes as needed. Each code holds the
/// crisis too, so any one code can be scanned on its own, in any order.
List<String> packFrames(CrisisEvent? event, List<Bulletin> bulletins, {int maxChars = 1100}) =>
    _pack(bulletins, (part) => Bundle(events: [?event], bulletins: part), maxChars);

/// The same for the Help board: requests first, then helper offers.
List<String> packBoard(CrisisEvent? event, List<Need> needs, List<Offer> offers, {int maxChars = 1100}) => _pack<Object>(
  [...needs, ...offers],
  (part) => Bundle(events: [?event], needs: part.whereType<Need>().toList(), offers: part.whereType<Offer>().toList()),
  maxChars,
);

/// Fills codes one item at a time, and starts a new code when the next item
/// would make one longer than [maxChars]. An item too big for a code gets a
/// code of its own.
List<String> _pack<T>(List<T> items, Bundle Function(List<T> part) make, int maxChars) {
  if (items.isEmpty) return [encodeBundle(make(<T>[]))];
  final frames = <String>[];
  var current = <T>[];
  for (final x in items) {
    final next = [...current, x];
    if (current.isNotEmpty && encodeBundle(make(next)).length > maxChars) {
      frames.add(encodeBundle(make(current)));
      current = [x];
    } else {
      current = next;
    }
  }
  frames.add(encodeBundle(make(current)));
  return frames;
}
