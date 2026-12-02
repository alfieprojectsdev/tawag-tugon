/// Trunkline + local auto-dial.
///
/// Many government offices publish one trunkline plus a local, e.g.
/// "(02) 8988-4242 local 8038". Android's dialer accepts post-dial digits in
/// a tel: URI:
///
///   ","  pause (about 3 s on GSM/VoLTE), then keep going on its own
///   ";"  wait: the in-call screen shows a button to send the rest
///
/// Post-dial digits start after the call connects, i.e. when the PBX picks
/// up, and go out as touch tones (DTMF). So "0289884242,,8038" rings the
/// trunkline, waits ~6 s into the auto-attendant greeting, then keys in the
/// local. That only works if the trunkline has an auto-attendant that
/// accepts a local; a line answered by a person still needs the person.
library;

/// One pause is roughly 3 s, so the default sends the local ~6 s after pickup.
const int defaultExtPauses = 2;

final RegExp _localSuffix = RegExp(
  r'\s*(?:local|loc\.?|extension|ext\.?|x)\s*[:#.]?\s*(\d+)\s*$',
  caseSensitive: false,
);

String _dialable(String s) => s.replaceAll(RegExp(r'[^\d+]'), '');

/// Splits a published number into its trunkline and its local, if any.
/// "(02) 8988-4242 local 8038" -> ("(02) 8988-4242", "8038").
({String trunk, String? local}) splitLocal(String phoneNumber) {
  final m = _localSuffix.firstMatch(phoneNumber);
  if (m == null) return (trunk: phoneNumber.trim(), local: null);
  return (trunk: phoneNumber.substring(0, m.start).trim(), local: m.group(1));
}

/// The local for a contact: the explicit `extension` field wins, otherwise
/// one written into the number itself ("... local 8038").
String? localFor(String phoneNumber, String? extension) {
  final explicit = _dialable(extension ?? '');
  if (explicit.isNotEmpty) return explicit;
  return splitLocal(phoneNumber).local;
}

/// The string to put after "tel:". `pauses` <= 0 uses a wait (";") so the
/// caller taps to send the local when the recording asks for it.
String buildDialString(
  String phoneNumber, {
  String? extension,
  int pauses = defaultExtPauses,
}) {
  final trunk = _dialable(splitLocal(phoneNumber).trunk);
  final local = localFor(phoneNumber, extension);
  if (local == null || local.isEmpty) return trunk;
  final separator = pauses <= 0 ? ';' : ',' * pauses;
  return '$trunk$separator$local';
}

/// What the directory row shows under the contact name.
String displayNumber(String phoneNumber, String? extension) {
  final explicit = _dialable(extension ?? '');
  if (explicit.isEmpty) return phoneNumber;
  // The explicit local is the one dialed, so drop any local written into
  // the number itself rather than showing two.
  return '${splitLocal(phoneNumber).trunk} loc. $explicit';
}
