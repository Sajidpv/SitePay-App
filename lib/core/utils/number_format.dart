/// Money / number formatting and parsing identical to the web app
/// (`Intl.NumberFormat('en-IN')`, `inr`, `parseNum`).
library;

import 'js_compat.dart';

String _groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

/// Half-expand rounding of the SHORTEST decimal representation of [v] (what
/// ICU does: `1.005` -> `1.01`, unlike `toStringAsFixed` which uses the exact
/// binary value and gives `1.00`).
String _roundShortest(double v, int frac) {
  final str = v.toString();
  if (str.contains('e') || str.contains('E')) return v.toStringAsFixed(frac);
  final dot = str.indexOf('.');
  final ip = dot < 0 ? str : str.substring(0, dot);
  final fp = dot < 0 ? '' : str.substring(dot + 1);
  if (fp.length <= frac) return frac == 0 ? ip : '$ip.${fp.padRight(frac, '0')}';
  final roundUp = fp.codeUnitAt(frac) >= 0x35; // '5'
  final kept = BigInt.parse('$ip${fp.substring(0, frac)}');
  final r = (roundUp ? kept + BigInt.one : kept).toString().padLeft(frac + 1, '0');
  final i2 = r.substring(0, r.length - frac);
  return frac == 0 ? i2 : '$i2.${r.substring(r.length - frac)}';
}

/// `new Intl.NumberFormat('en-IN', {maximumFractionDigits: [maxFrac]}).format(n)`
/// (half-expand rounding, Indian grouping, trailing zeros dropped).
String formatIndian(num n, {int maxFrac = 0}) {
  final d = n.toDouble();
  if (d.isNaN) return 'NaN';
  if (d.isInfinite) return d < 0 ? '-∞' : '∞';
  final neg = d.isNegative;
  final fixed = _roundShortest(d.abs(), maxFrac);
  final dot = fixed.indexOf('.');
  final intPart = dot < 0 ? fixed : fixed.substring(0, dot);
  var frac = dot < 0 ? '' : fixed.substring(dot + 1);
  while (frac.endsWith('0')) {
    frac = frac.substring(0, frac.length - 1);
  }
  return '${neg ? '-' : ''}${_groupIndian(intPart)}${frac.isEmpty ? '' : '.$frac'}';
}

/// The web `inr`: `₹1,05,000`, `-₹500` (whole rupees).
String inr(num n) {
  final d = n.toDouble();
  return (d < 0 ? '-₹' : '₹') + formatIndian(d.abs());
}

/// Estimate money: up to 2 decimals (`₹1,234.5`).
String estMoney(num n) => '₹${formatIndian(n, maxFrac: 2)}';

/// Estimate quantity: up to 4 decimals.
String estQty(num n) => formatIndian(n, maxFrac: 4);

final RegExp _numRe = RegExp(r'^(\d{1,10}(\.\d{0,4})?|\.\d{1,4})$');

/// Strict number parser (web `parseNum`): digits with one optional decimal
/// point, at most 1e9; no exponent, sign, Infinity or trailing junk.
/// Returns `double.nan` when invalid.
double parseNum(Object? text) {
  final x = jsTrim((text == null ? '' : text.toString()).replaceAll(',', ''));
  if (!_numRe.hasMatch(x)) return double.nan;
  final v = double.parse(x.endsWith('.') ? x.substring(0, x.length - 1) : x);
  return v <= 1e9 ? v : double.nan;
}
