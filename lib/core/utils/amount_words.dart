/// Amount in words, Indian numbering: `Rupees Six Thousand Two Hundred Only`,
/// `Rupees One Lakh Five Thousand and Fifty Paise Only`.
///
/// Pure Dart. English on purpose (formal documents and cheques are written in
/// English words even for a Malayalam user).
library;

import 'js_compat.dart';

const List<String> _ones = [
  '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten', //
  'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen',
];
const List<String> _tens = ['', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'];

String _below100(int n) => n < 20 ? _ones[n] : (_tens[n ~/ 10] + (n % 10 == 0 ? '' : ' ${_ones[n % 10]}'));

String _below1000(int n) {
  final h = n ~/ 100, r = n % 100;
  return [if (h > 0) '${_ones[h]} Hundred', if (r > 0) _below100(r)].join(' ');
}

/// Whole number in Indian words (`0` → `Zero`). Up to 99,99,99,99,999.
String numberInWords(int n) {
  if (n < 0) return 'Minus ${numberInWords(-n)}';
  if (n == 0) return 'Zero';
  final parts = <String>[];
  var rest = n;
  final arab = rest ~/ 1000000000;
  rest %= 1000000000;
  final crore = rest ~/ 10000000;
  rest %= 10000000;
  final lakh = rest ~/ 100000;
  rest %= 100000;
  final thousand = rest ~/ 1000;
  rest %= 1000;
  if (arab > 0) parts.add('${_below1000(arab)} Arab');
  if (crore > 0) parts.add('${_below100(crore)} Crore');
  if (lakh > 0) parts.add('${_below100(lakh)} Lakh');
  if (thousand > 0) parts.add('${_below100(thousand)} Thousand');
  if (rest > 0) parts.add(_below1000(rest));
  return parts.join(' ');
}

/// `Rupees Six Thousand Two Hundred Only`. Amounts are rounded to paise like
/// the rest of the app (`r2`); negative values use the absolute amount.
String amountInWords(num amount) {
  final v = r2(amount.abs().toDouble());
  var rupees = v.floor();
  var paise = jsRound((v - rupees) * 100).toInt();
  if (paise >= 100) {
    rupees += 1;
    paise = 0;
  }
  final r = 'Rupees ${numberInWords(rupees)}';
  if (paise == 0) return '$r Only';
  return '$r and ${numberInWords(paise)} Paise Only';
}
