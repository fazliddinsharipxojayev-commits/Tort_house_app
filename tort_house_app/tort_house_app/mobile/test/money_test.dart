import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/core/utils/money.dart';

void main() {
  group('formatMoney', () {
    test('separates thousands with spaces and appends the local currency', () {
      expect(formatMoney(189000), '189 000 so\'m');
      expect(formatMoney(9500), '9 500 so\'m');
      expect(formatMoney(0), '0 so\'m');
    });

    test('preserves a negative sign', () {
      expect(formatMoney(-15000), '-15 000 so\'m');
    });
  });
}
