import 'package:flutter/material.dart';

import 'triage.dart';

/// The three kinds of situation Sanad covers.
enum CrisisGroup {
  natural('Natural disaster'),
  local('Local emergency'),
  everyday('Everyday help');

  const CrisisGroup(this.label);
  final String label;
}

/// Kinds of crisis. A crisis is an [CrisisEvent]; needs and offers belong to one.
/// Stored by name, so new kinds can be added without breaking old data.
enum CrisisType {
  flood('Flood', Icons.flood_rounded, CrisisGroup.natural),
  landslide('Landslide', Icons.landslide_rounded, CrisisGroup.natural),
  storm('Storm', Icons.thunderstorm_rounded, CrisisGroup.natural),
  haze('Haze', Icons.masks_rounded, CrisisGroup.natural),
  earthquake('Earthquake', Icons.vibration_rounded, CrisisGroup.natural),
  tsunami('Tsunami', Icons.tsunami_rounded, CrisisGroup.natural),
  fire('Fire', Icons.local_fire_department_rounded, CrisisGroup.local),
  outage('Power or water cut', Icons.power_off_rounded, CrisisGroup.local),
  building('Building damage', Icons.domain_disabled_rounded, CrisisGroup.local),
  missing('Missing person', Icons.person_search_rounded, CrisisGroup.local),
  other('Other', Icons.emergency_rounded, CrisisGroup.local),
  neighbour('Neighbour help', Icons.diversity_1_rounded, CrisisGroup.everyday);

  const CrisisType(this.label, this.icon, this.group);
  final String label;
  final IconData icon;
  final CrisisGroup group;

  /// The kinds of need most likely in this crisis, shown first in the form.
  List<NeedCategory> get likelyNeeds => switch (this) {
    flood || tsunami => const [NeedCategory.rescue, NeedCategory.water, NeedCategory.food, NeedCategory.shelter],
    landslide || earthquake || building => const [NeedCategory.rescue, NeedCategory.medical, NeedCategory.shelter, NeedCategory.cleanup],
    storm => const [NeedCategory.shelter, NeedCategory.power, NeedCategory.cleanup, NeedCategory.food],
    haze => const [NeedCategory.medical, NeedCategory.care, NeedCategory.transport],
    fire => const [NeedCategory.rescue, NeedCategory.medical, NeedCategory.shelter, NeedCategory.food],
    outage => const [NeedCategory.power, NeedCategory.water, NeedCategory.medical, NeedCategory.food],
    missing => const [NeedCategory.search, NeedCategory.transport],
    neighbour => const [NeedCategory.care, NeedCategory.food, NeedCategory.transport, NeedCategory.medical],
    other => const [],
  };
}

enum NeedCategory {
  rescue('Rescue', Icons.support_rounded),
  medical('Medical', Icons.medical_services_rounded),
  search('Search', Icons.person_search_rounded),
  water('Water', Icons.water_drop_rounded),
  food('Food', Icons.restaurant_rounded),
  shelter('Shelter', Icons.night_shelter_rounded),
  power('Power', Icons.bolt_rounded),
  transport('Transport', Icons.directions_car_rounded),
  care('Care', Icons.elderly_rounded),
  cleanup('Clean-up', Icons.cleaning_services_rounded),
  other('Other', Icons.more_horiz_rounded);

  const NeedCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  /// All kinds, with the ones likely in [type] first.
  static List<NeedCategory> orderedFor(CrisisType? type) {
    final first = type?.likelyNeeds ?? const <NeedCategory>[];
    return [
      ...first,
      for (final c in values)
        if (!first.contains(c)) c,
    ];
  }
}

/// Who is at extra risk in a need.
enum NeedFlag {
  elderly('Elderly'),
  disabled('Disabled'),
  pregnant('Pregnant'),
  child('Child'),
  medical('Medical condition');

  const NeedFlag(this.label);
  final String label;
}

enum Capability {
  boat('Boat', Icons.directions_boat_rounded),
  fourByFour('4x4', Icons.directions_car_filled_rounded),
  lorry('Lorry', Icons.local_shipping_rounded),
  medic('Medic', Icons.medical_services_rounded),
  cook('Cook', Icons.soup_kitchen_rounded),
  hands('Strong hands', Icons.handyman_rounded),
  shelter('Shelter space', Icons.house_rounded),
  generator('Generator', Icons.electrical_services_rounded),
  driver('Car', Icons.directions_car_rounded);

  const Capability(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// open → claimed → onTheWay → done, or cancelled. Status only moves forward;
/// a claim can be released, which sends the need back to open.
enum NeedStatus {
  open('Open'),
  claimed('Claimed'),
  onTheWay('On the way'),
  done('Done'),
  cancelled('Cancelled');

  const NeedStatus(this.label);
  final String label;

  bool get isActive => this != done && this != cancelled;
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

DateTime _time(Object? ms) => DateTime.fromMillisecondsSinceEpoch((ms as num?)?.toInt() ?? 0);

/// One crisis: a flood in an area, a fire, and so on.
class CrisisEvent {
  final String id;
  final String name;
  final CrisisType type;
  final String area;
  final double lat;
  final double lng;
  final DateTime startedAt;
  final bool demo;

  /// The crisis public key (Ed25519, base64url). Every bulletin's chain must
  /// end here. Null for a crisis made before keys existed.
  final String? rootKey;

  const CrisisEvent({
    required this.id,
    required this.name,
    required this.type,
    required this.area,
    required this.lat,
    required this.lng,
    required this.startedAt,
    this.demo = false,
    this.rootKey,
  });

  CrisisEvent withRootKey(String key) =>
      CrisisEvent(id: id, name: name, type: type, area: area, lat: lat, lng: lng, startedAt: startedAt, demo: demo, rootKey: key);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'area': area,
    'lat': lat,
    'lng': lng,
    'startedAt': startedAt.millisecondsSinceEpoch,
    'demo': demo,
    if (rootKey != null) 'rootKey': rootKey,
  };

  factory CrisisEvent.fromJson(Map<String, Object?> j) => CrisisEvent(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    type: _byName(CrisisType.values, j['type'], CrisisType.other),
    area: j['area'] as String? ?? '',
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    startedAt: _time(j['startedAt']),
    demo: j['demo'] == true,
    rootKey: j['rootKey'] as String?,
  );
}

/// One step in a need's history: who changed the status, and when.
class StatusStep {
  final NeedStatus status;
  final String byId;
  final String byName;
  final DateTime at;

  const StatusStep({required this.status, required this.byId, required this.byName, required this.at});

  Map<String, Object?> toJson() => {'status': status.name, 'byId': byId, 'byName': byName, 'at': at.millisecondsSinceEpoch};

  factory StatusStep.fromJson(Map<String, Object?> j) => StatusStep(
    status: _byName(NeedStatus.values, j['status'], NeedStatus.open),
    byId: j['byId'] as String? ?? '',
    byName: j['byName'] as String? ?? '',
    at: _time(j['at']),
  );
}

/// A request for help.
class Need {
  final String id;
  final String eventId;
  final NeedCategory category;
  final int people;
  final Set<NeedFlag> flags;
  final double lat;
  final double lng;
  final String note;
  final String? phone;
  final NeedStatus status;
  final String createdById;
  final String createdByName;
  final String? claimedById;
  final String? claimedByName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version;
  final List<StatusStep> history;

  /// Danger signs found when the request came in by phone ("Take a call").
  final Set<DangerSign> signs;

  /// When the helper expects to arrive, set when they mark "On the way".
  final DateTime? etaAt;

  const Need({
    required this.id,
    required this.eventId,
    required this.category,
    required this.people,
    required this.flags,
    required this.lat,
    required this.lng,
    required this.note,
    required this.phone,
    required this.status,
    required this.createdById,
    required this.createdByName,
    required this.claimedById,
    required this.claimedByName,
    required this.createdAt,
    required this.updatedAt,
    required this.version,
    required this.history,
    this.signs = const {},
    this.etaAt,
  });

  Need copyWith({
    NeedStatus? status,
    String? Function()? claimedById,
    String? Function()? claimedByName,
    DateTime? updatedAt,
    int? version,
    List<StatusStep>? history,
    DateTime? Function()? etaAt,
  }) => Need(
    id: id,
    eventId: eventId,
    category: category,
    people: people,
    flags: flags,
    lat: lat,
    lng: lng,
    note: note,
    phone: phone,
    status: status ?? this.status,
    createdById: createdById,
    createdByName: createdByName,
    claimedById: claimedById != null ? claimedById() : this.claimedById,
    claimedByName: claimedByName != null ? claimedByName() : this.claimedByName,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    version: version ?? this.version,
    history: history ?? this.history,
    signs: signs,
    etaAt: etaAt != null ? etaAt() : this.etaAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'eventId': eventId,
    'category': category.name,
    'people': people,
    'flags': [for (final f in flags) f.name],
    'lat': lat,
    'lng': lng,
    'note': note,
    'phone': phone,
    'status': status.name,
    'createdById': createdById,
    'createdByName': createdByName,
    'claimedById': claimedById,
    'claimedByName': claimedByName,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'version': version,
    'history': [for (final h in history) h.toJson()],
    if (signs.isNotEmpty) 'signs': [for (final s in signs) s.name],
    if (etaAt != null) 'etaAt': etaAt!.millisecondsSinceEpoch,
  };

  factory Need.fromJson(Map<String, Object?> j) => Need(
    id: j['id'] as String,
    eventId: j['eventId'] as String? ?? '',
    category: _byName(NeedCategory.values, j['category'], NeedCategory.other),
    people: (j['people'] as num?)?.toInt() ?? 1,
    flags: {for (final f in (j['flags'] as List? ?? const [])) _byName(NeedFlag.values, f, NeedFlag.medical)},
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    note: j['note'] as String? ?? '',
    phone: j['phone'] as String?,
    status: _byName(NeedStatus.values, j['status'], NeedStatus.open),
    createdById: j['createdById'] as String? ?? '',
    createdByName: j['createdByName'] as String? ?? '',
    claimedById: j['claimedById'] as String?,
    claimedByName: j['claimedByName'] as String?,
    createdAt: _time(j['createdAt']),
    updatedAt: _time(j['updatedAt']),
    version: (j['version'] as num?)?.toInt() ?? 1,
    history: [for (final h in (j['history'] as List? ?? const [])) StatusStep.fromJson((h as Map).cast<String, Object?>())],
    signs: {
      for (final s in DangerSign.values)
        if ((j['signs'] as List? ?? const []).contains(s.name)) s,
    },
    etaAt: j['etaAt'] == null ? null : _time(j['etaAt']),
  );
}

/// A volunteer's offer of help.
class Offer {
  final String id;
  final String eventId;
  final String userId;
  final String name;
  final Set<Capability> capabilities;
  final double radiusKm;
  final DateTime availableUntil;
  final double lat;
  final double lng;
  final String note;
  final String? phone;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version;

  const Offer({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.name,
    required this.capabilities,
    required this.radiusKm,
    required this.availableUntil,
    required this.lat,
    required this.lng,
    required this.note,
    required this.phone,
    required this.createdAt,
    required this.updatedAt,
    required this.version,
  });

  bool isAvailable(DateTime now) => availableUntil.isAfter(now);

  Offer copyWith({DateTime? availableUntil, DateTime? updatedAt, int? version}) => Offer(
    id: id,
    eventId: eventId,
    userId: userId,
    name: name,
    capabilities: capabilities,
    radiusKm: radiusKm,
    availableUntil: availableUntil ?? this.availableUntil,
    lat: lat,
    lng: lng,
    note: note,
    phone: phone,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    version: version ?? this.version,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'eventId': eventId,
    'userId': userId,
    'name': name,
    'capabilities': [for (final c in capabilities) c.name],
    'radiusKm': radiusKm,
    'availableUntil': availableUntil.millisecondsSinceEpoch,
    'lat': lat,
    'lng': lng,
    'note': note,
    'phone': phone,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'version': version,
  };

  factory Offer.fromJson(Map<String, Object?> j) => Offer(
    id: j['id'] as String,
    eventId: j['eventId'] as String? ?? '',
    userId: j['userId'] as String? ?? '',
    name: j['name'] as String? ?? '',
    capabilities: {for (final c in (j['capabilities'] as List? ?? const [])) _byName(Capability.values, c, Capability.hands)},
    radiusKm: (j['radiusKm'] as num?)?.toDouble() ?? 5,
    availableUntil: _time(j['availableUntil']),
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    note: j['note'] as String? ?? '',
    phone: j['phone'] as String?,
    createdAt: _time(j['createdAt']),
    updatedAt: _time(j['updatedAt']),
    version: (j['version'] as num?)?.toInt() ?? 1,
  );
}

/// The person using this phone.
/// What the person mostly does in Sanad. It sets the Help tab's headline and
/// can be changed any time from the Me tab.
enum Role {
  needHelp('I need help'),
  canHelp('I can help');

  const Role(this.label);
  final String label;
}

class Profile {
  final String id;
  final String name;
  final String? phone;
  final Role role;

  const Profile({required this.id, required this.name, this.phone, this.role = Role.canHelp});

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'phone': phone, 'role': role.name};

  factory Profile.fromJson(Map<String, Object?> j) =>
      Profile(id: j['id'] as String, name: j['name'] as String? ?? '', phone: j['phone'] as String?, role: _byName(Role.values, j['role'], Role.canHelp));
}

/// Malaysia's emergency number for police, ambulance and fire and rescue.
/// TODO verify: Wikipedia's list of emergency numbers (read 2026-12-19) gives
/// 999 for all three, and 112 from mobiles; the direct Bomba line 994 may
/// have been retired, so Sanad dials 999 for every service.
const emergencyNumber = '999';

/// Who to ask for on the emergency call. Every one dials [emergencyNumber].
enum EmergencyService {
  general('Emergency', Icons.sos_rounded),
  ambulance('Ambulance', Icons.emergency_rounded),
  fire('Fire and Rescue', Icons.local_fire_department_rounded),
  police('Police', Icons.local_police_rounded);

  const EmergencyService(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// An emergency call started from Sanad, kept on this phone for History.
class CallLog {
  final String id;
  final EmergencyService service;
  final DateTime at;
  final double? lat;
  final double? lng;

  const CallLog({required this.id, required this.service, required this.at, this.lat, this.lng});

  Map<String, Object?> toJson() => {'id': id, 'service': service.name, 'at': at.millisecondsSinceEpoch, 'lat': lat, 'lng': lng};

  factory CallLog.fromJson(Map<String, Object?> j) => CallLog(
    id: j['id'] as String,
    service: _byName(EmergencyService.values, j['service'], EmergencyService.general),
    at: _time(j['at']),
    lat: (j['lat'] as num?)?.toDouble(),
    lng: (j['lng'] as num?)?.toDouble(),
  );
}

/// Medical info for helpers in an emergency, like a phone's medical ID. It
/// stays on this phone and is never shared by QR.
class MedicalInfo {
  static const bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  final String? bloodType;
  final String allergies;
  final String conditions;
  final String contactName;
  final String contactPhone;

  const MedicalInfo({this.bloodType, this.allergies = '', this.conditions = '', this.contactName = '', this.contactPhone = ''});

  static const empty = MedicalInfo();

  bool get isEmpty => bloodType == null && allergies.isEmpty && conditions.isEmpty && contactName.isEmpty && contactPhone.isEmpty;

  Map<String, Object?> toJson() => {
    'bloodType': bloodType,
    'allergies': allergies,
    'conditions': conditions,
    'contactName': contactName,
    'contactPhone': contactPhone,
  };

  factory MedicalInfo.fromJson(Map<String, Object?> j) => MedicalInfo(
    bloodType: bloodTypes.contains(j['bloodType']) ? j['bloodType'] as String : null,
    allergies: j['allergies'] as String? ?? '',
    conditions: j['conditions'] as String? ?? '',
    contactName: j['contactName'] as String? ?? '',
    contactPhone: j['contactPhone'] as String? ?? '',
  );
}
