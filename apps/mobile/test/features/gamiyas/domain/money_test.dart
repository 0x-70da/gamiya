import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/features/gamiyas/domain/money.dart';

void main() {
  group('parsePiasters', () {
    test(
      'parses whole pounds and fractional piasters without floating point',
      () {
        expect(parsePiasters('1,234.50'), 123450);
        expect(parsePiasters('25'), 2500);
        expect(parsePiasters('0.01'), 1);
      },
    );

    test('accepts Arabic and Persian numerals and decimal separators', () {
      expect(parsePiasters('١٢٣٫٤٥'), 12345);
      expect(parsePiasters('۱۲۳.۴'), 12340);
    });

    test('rejects zero, negatives, excess precision, and overflow', () {
      expect(parsePiasters('0'), isNull);
      expect(parsePiasters('-10'), isNull);
      expect(parsePiasters('12.345'), isNull);
      expect(parsePiasters('999999999999999999999999999999'), isNull);
    });
  });

  test('formats piasters in English and Arabic without float rounding', () {
    expect(formatPiasters(12550, 'en'), 'EGP 125.50');
    expect(formatPiasters(1, 'en'), 'EGP 0.01');
    expect(formatPiasters(12550, 'ar_EG'), startsWith('ج.م '));
    expect(formatPiasters(1, 'ar_EG'), contains('٫'));
  });
}
