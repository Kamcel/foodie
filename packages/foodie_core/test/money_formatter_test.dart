import 'package:flutter_test/flutter_test.dart';
import 'package:foodie_core/foodie_core.dart';

void main() {
  group('MoneyFormatter', () {
    test('formats kobo to Naira with symbol and decimals', () {
      expect(MoneyFormatter.formatKobo(150050), '₦1,500.50');
      expect(MoneyFormatter.formatKobo(0), '₦0.00');
    });

    test('trims zero decimals when requested', () {
      expect(
        MoneyFormatter.formatKobo(350000, trimZeroDecimals: true),
        '₦3,500',
      );
      expect(
        MoneyFormatter.formatKobo(350050, trimZeroDecimals: true),
        '₦3,500.50',
      );
    });

    test('converts between naira and kobo accurately', () {
      expect(MoneyFormatter.nairaToKobo(1250.75), 125075);
      expect(MoneyFormatter.koboToNaira(125075), 1250.75);
    });
  });

  group('DateFormatter', () {
    test('parses UTC ISO string to local DateTime', () {
      final local = DateFormatter.parseUtcToLocal('2026-12-07T19:00:00Z');
      expect(local.isUtc, isFalse);
      expect(local.toUtc().hour, 19);
    });
  });
}
