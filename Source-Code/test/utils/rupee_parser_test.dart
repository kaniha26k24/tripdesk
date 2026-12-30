import 'package:flutter_test/flutter_test.dart';
import 'package:tripdesk/utils/rupee_parser.dart';

void main() {
  group('RupeeParser', () {
    test('converts rupees and decimals to exact paise', () {
      expect(RupeeParser.parsePaise('12.34'), 1234);
      expect(RupeeParser.parsePaise('12.3'), 1230);
      expect(RupeeParser.parsePaise('12'), 1200);
      expect(RupeeParser.parsePaise('.5'), 50);
      expect(RupeeParser.parsePaise('10000000'), 1000000000);
    });

    test('rejects invalid zero negative and excessive values', () {
      expect(RupeeParser.parsePaise(''), isNull);
      expect(RupeeParser.parsePaise('0'), isNull);
      expect(RupeeParser.parsePaise('-1'), isNull);
      expect(RupeeParser.parsePaise('abc'), isNull);
      expect(RupeeParser.parsePaise('12.345'), isNull);
      expect(RupeeParser.parsePaise('10000000.01'), isNull);
    });

    test('rounding beyond two decimals is rejected', () {
      expect(RupeeParser.parsePaise('1.999'), isNull);
      expect(RupeeParser.parsePaise('1.995'), isNull);
      expect(RupeeParser.error('1.995'), contains('2 decimal'));
    });
  });
}
