/// Short codes a person can read out loud.
library;

const _olc = '23456789CFGHJMPQRVWX';

/// The place as a 10-digit Plus Code (Open Location Code), about a 14 m
/// square, such as "8FVC9G8F+6X". The public algorithm from
/// github.com/google/open-location-code; maps apps understand it.
String plusCode(double lat, double lng) {
  final la = lat.clamp(-90.0, 90.0 - 1e-9);
  var lo = (lng + 180) % 360;
  if (lo < 0) lo += 360;
  var latVal = ((la + 90) * 8000).floor();
  var lngVal = (lo * 8000).floor();
  var code = '';
  for (var i = 0; i < 5; i++) {
    code = '${_olc[latVal % 20]}${_olc[lngVal % 20]}$code';
    latVal ~/= 20;
    lngVal ~/= 20;
  }
  return '${code.substring(0, 8)}+${code.substring(8)}';
}

/// "8FVC 9G8F+6X": a space after four, easier to read out.
String spacedPlusCode(String code) => '${code.substring(0, 4)} ${code.substring(4)}';

const _ref = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

/// A short reference for a record, such as "SND-K7Q2MX", made from its id
/// (FNV-1a hash). No 0, 1, I or O, so it is easy to say and type.
String refCode(String id) {
  var h = 0x811c9dc5;
  for (final c in id.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  var s = '';
  for (var i = 0; i < 6; i++) {
    s += _ref[h & 31];
    h >>= 5;
  }
  return 'SND-$s';
}

/// An SMS link with the text filled in, for the phone's own SMS app. Spaces
/// are written as %20, not +, which some SMS apps would show as is.
Uri smsUri(String body, {String? to}) => Uri(scheme: 'sms', path: to ?? '', query: 'body=${Uri.encodeComponent(body)}');
