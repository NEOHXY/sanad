import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/domain/codes.dart';

void main() {
  group('plus code', () {
    test('matches the Open Location Code example for Zurich', () {
      expect(plusCode(47.365562, 8.524968), '8FVC9G8F+6X');
    });

    test('works south and west of zero, and at the edges', () {
      final code = plusCode(-33.8688, 151.2093);
      expect(code, hasLength(11));
      expect(code[8], '+');
      expect(plusCode(90, 180), hasLength(11));
      expect(plusCode(-90, -180), hasLength(11));
    });

    test('is spaced after four for reading out', () {
      expect(spacedPlusCode('8FVC9G8F+6X'), '8FVC 9G8F+6X');
    });
  });

  group('reference code', () {
    test('is short, stable and easy to say', () {
      final a = refCode('3f9a2c10-0000-4000-8000-000000000000');
      expect(a, matches(RegExp(r'^SND-[2-9A-HJ-NP-Z]{6}$')));
      expect(refCode('3f9a2c10-0000-4000-8000-000000000000'), a);
      expect(refCode('n1'), isNot(refCode('n2')));
    });
  });
}
