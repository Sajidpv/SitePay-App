/// Helpers that reproduce JavaScript semantics the web app relies on, so that
/// every number and string the Dart port produces is identical to the web one.
library;

/// `Math.round` (rounds .5 towards +infinity, unlike Dart's `round()`).
double jsRound(num x) {
  final d = x.toDouble();
  if (d.isNaN || d.isInfinite) return d;
  final f = d.floorToDouble();
  return (d - f >= 0.5) ? f + 1 : f;
}

/// The web `r2`: round to 2 decimals the JS way.
double r2(num x) => jsRound(x * 100) / 100;

/// The web `num0`: finite number or 0.
double num0(num? x) => (x != null && x.isFinite) ? x.toDouble() : 0;

/// `String(v)` for the values that appear in `t()` templates and labels:
/// integral doubles print without `.0` (JS `String(100)` is `100`).
String jsString(Object? v) {
  if (v == null) return 'null';
  if (v is double) {
    if (v.isNaN) return 'NaN';
    if (v.isInfinite) return v < 0 ? '-Infinity' : 'Infinity';
    if (v == v.truncateToDouble() && v.abs() < 1e21) {
      return v.toInt() == 0 && v.isNegative ? '0' : v.toInt().toString();
    }
    final s = v.toString();
    if (s.contains('e')) {
      // Dart prints 1e-7 as 1e-7 and 1.5e+22 as 1.5e+22: same as JS.
      return s;
    }
    return s;
  }
  return v.toString();
}

/// Integral doubles become ints so JSON written by Dart equals JSON written by
/// `JSON.stringify` in the web app (`100`, not `100.0`).
Object jn(double v) {
  if (v.isFinite && v == v.truncateToDouble() && v.abs() < 1e15) {
    return v.toInt();
  }
  return v;
}

/// Nullable variant of [jn].
Object? jnn(double? v) => v == null ? null : jn(v);

/// JavaScript `String.prototype.trim` whitespace set (differs from Dart's
/// `trim()` on U+0085).
String jsTrim(String s) {
  bool ws(int c) =>
      c == 0x09 ||
      c == 0x0A ||
      c == 0x0B ||
      c == 0x0C ||
      c == 0x0D ||
      c == 0x20 ||
      c == 0xA0 ||
      c == 0x1680 ||
      (c >= 0x2000 && c <= 0x200A) ||
      c == 0x2028 ||
      c == 0x2029 ||
      c == 0x202F ||
      c == 0x205F ||
      c == 0x3000 ||
      c == 0xFEFF;
  var a = 0;
  var b = s.length;
  while (a < b && ws(s.codeUnitAt(a))) {
    a++;
  }
  while (b > a && ws(s.codeUnitAt(b - 1))) {
    b--;
  }
  return s.substring(a, b);
}

/// The web `str(x, n)`: a string cut to `n` UTF-16 units, anything else ''.
String str(Object? x, int n) {
  if (x is String) return x.length > n ? x.substring(0, n) : x;
  return '';
}

/// The web `trimS(x, n)`.
String trimS(Object? x, int n) => jsTrim(str(x, n));

/// Approximation of `String.prototype.localeCompare` (ICU root collation, the
/// default in browsers): case/accent-insensitive first, then accents, then
/// lower-case before upper-case. Whitespace < punctuation < digits < letters.
int jsLocaleCompare(String a, String b) {
  final ka = _CollKey(a);
  final kb = _CollKey(b);
  final n = ka.primary.length < kb.primary.length ? ka.primary.length : kb.primary.length;
  for (var i = 0; i < n; i++) {
    if (ka.primary[i] != kb.primary[i]) return ka.primary[i] < kb.primary[i] ? -1 : 1;
  }
  if (ka.primary.length != kb.primary.length) return ka.primary.length < kb.primary.length ? -1 : 1;
  for (var i = 0; i < n; i++) {
    if (ka.secondary[i] != kb.secondary[i]) return ka.secondary[i] < kb.secondary[i] ? -1 : 1;
  }
  for (var i = 0; i < n; i++) {
    if (ka.tertiary[i] != kb.tertiary[i]) return ka.tertiary[i] < kb.tertiary[i] ? -1 : 1;
  }
  return 0;
}

/// ICU root order of ASCII punctuation / symbols (all below digits).
// ignore: prefer_single_quotes
const String _punctOrder = r"_-,;:!?.'" '"' r"()[]{}@*/\&#%`^+<=>|~$";

const Map<String, String> _expansions = {'æ': 'ae', 'ß': 'ss', 'œ': 'oe'};

const Map<String, String> _baseLetters = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a',
  'ç': 'c', 'ø': 'o', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i', 'ñ': 'n',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ō': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u', 'ý': 'y', 'ÿ': 'y',
};

class _CollKey {
  _CollKey(String s) {
    for (final r0 in s.runes) {
      final ch0 = String.fromCharCode(r0);
      final low0 = ch0.toLowerCase();
      final exp = _expansions[low0];
      if (exp != null) {
        for (final e in exp.runes) {
          _add(String.fromCharCode(e), upper: low0 != ch0, accent: 1);
        }
        continue;
      }
      _add(ch0);
    }
  }

  void _add(String ch, {bool? upper, int accent = 0}) {
    {
      final lower = ch.toLowerCase();
      final isUpper = upper ?? (lower != ch);
      final base = _baseLetters[lower];
      final accent2 = base != null ? 1 : accent;
      final c = (base ?? lower).runes.first;
      int group;
      if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0xA0) {
        group = 0;
      } else if (c >= 0x30 && c <= 0x39) {
        group = 2;
      } else if ((c >= 0xA2 && c <= 0xA5) || (c >= 0x20A0 && c <= 0x20CF)) {
        group = 1; // currency symbols sort with the symbols, after `$`
      } else if ((c >= 0x61 && c <= 0x7A) || c >= 0x80) {
        group = 3;
      } else {
        group = 1;
      }
      var pc = c;
      if (group == 1) {
        final k = _punctOrder.indexOf(String.fromCharCode(c));
        if (k >= 0) {
          pc = k;
        } else if (c >= 0x80) {
          pc = 1000 + c;
        }
      }
      primary.add(group * 0x200000 + pc);
      secondary.add(accent2);
      tertiary.add(isUpper ? 1 : 0);
    }
  }
  final List<int> primary = [];
  final List<int> secondary = [];
  final List<int> tertiary = [];
}
