import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/utils/amount_words.dart';

void main() {
  group('amountInWords', () {
    test('examples', () {
      expect(amountInWords(6200), 'Rupees Six Thousand Two Hundred Only');
      expect(amountInWords(0), 'Rupees Zero Only');
      expect(amountInWords(1), 'Rupees One Only');
      expect(amountInWords(19), 'Rupees Nineteen Only');
      expect(amountInWords(20), 'Rupees Twenty Only');
      expect(amountInWords(21), 'Rupees Twenty One Only');
      expect(amountInWords(100), 'Rupees One Hundred Only');
      expect(amountInWords(101), 'Rupees One Hundred One Only');
      expect(amountInWords(999), 'Rupees Nine Hundred Ninety Nine Only');
      expect(amountInWords(1000), 'Rupees One Thousand Only');
      expect(amountInWords(12345), 'Rupees Twelve Thousand Three Hundred Forty Five Only');
    });

    test('Indian lakh / crore grouping', () {
      expect(amountInWords(100000), 'Rupees One Lakh Only');
      expect(amountInWords(105000), 'Rupees One Lakh Five Thousand Only');
      expect(amountInWords(1234567), 'Rupees Twelve Lakh Thirty Four Thousand Five Hundred Sixty Seven Only');
      expect(amountInWords(10000000), 'Rupees One Crore Only');
      expect(amountInWords(123456789), 'Rupees Twelve Crore Thirty Four Lakh Fifty Six Thousand Seven Hundred Eighty Nine Only');
    });

    test('paise', () {
      expect(amountInWords(6200.5), 'Rupees Six Thousand Two Hundred and Fifty Paise Only');
      expect(amountInWords(0.99), 'Rupees Zero and Ninety Nine Paise Only');
      expect(amountInWords(10.01), 'Rupees Ten and One Paise Only');
      // 2-decimal rounding like the rest of the app (r2): 1.005 -> 1.01 in JS rounding
      expect(amountInWords(2.999), 'Rupees Three Only');
    });

    test('negative uses the absolute amount', () {
      expect(amountInWords(-500), 'Rupees Five Hundred Only');
    });
  });
}
