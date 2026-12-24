/// Deterministic document numbers: derived from the record id / date, never
/// random per render (`RCP-20261220-7K2Q`).
library;

/// FNV-1a 32-bit hash of [s].
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final u in s.codeUnits) {
    h ^= u;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

const String _alphabet = '0123456789ABCDEFGHJKLMNPQRSTUVWXYZ'; // no I / O

/// 4 characters from the hash of [seed].
String shortCode(String seed, {int length = 4}) {
  var h = stableHash(seed);
  final b = StringBuffer();
  for (var i = 0; i < length; i++) {
    b.write(_alphabet[h % _alphabet.length]);
    h ~/= _alphabet.length;
    if (h == 0) h = stableHash('$seed#$i');
  }
  return b.toString();
}

/// `PREFIX-YYYYMMDD-XXXX`. [date] is `yyyy-MM-dd` (anything else: digits only).
String docNumber(String prefix, String date, String seed) {
  final digits = date.replaceAll(RegExp(r'[^0-9]'), '');
  final d = digits.length >= 8 ? digits.substring(0, 8) : digits.padRight(8, '0');
  return '$prefix-$d-${shortCode('$prefix|$date|$seed')}';
}

/// File-safe stem (`Raju K` → `Raju-K`).
String safeFileName(String s) {
  final r = s.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return r.isEmpty ? 'report' : r;
}
