import 'package:flutter_test/flutter_test.dart';
import 'package:solulab_scanner/shared/parsers/luhn_validator.dart';

void main() {
  group('LuhnValidator', () {
    group('isValidCard — valid numbers', () {
      test('Visa test number 4111111111111111 passes', () {
        expect(LuhnValidator.isValidCard('4111111111111111'), isTrue);
      });

      test('Mastercard test number 5500005555555559 passes', () {
        expect(LuhnValidator.isValidCard('5500005555555559'), isTrue);
      });

      test('Amex test number 378282246310005 passes', () {
        expect(LuhnValidator.isValidCard('378282246310005'), isTrue);
      });

      test('Visa with spaces 4111 1111 1111 1111 passes', () {
        expect(LuhnValidator.isValidCard('4111 1111 1111 1111'), isTrue);
      });

      test('Number with dashes 4111-1111-1111-1111 passes', () {
        expect(LuhnValidator.isValidCard('4111-1111-1111-1111'), isTrue);
      });

      test('Discover test number 6011111111111117 passes', () {
        expect(LuhnValidator.isValidCard('6011111111111117'), isTrue);
      });

      test('Visa test number 4012888888881881 passes', () {
        expect(LuhnValidator.isValidCard('4012888888881881'), isTrue);
      });
    });

    group('isValidCard — invalid numbers', () {
      test('All zeros fails', () {
        expect(LuhnValidator.isValidCard('0000000000000000'), isFalse);
      });

      test('Random 16-digit number 1234567890123456 fails', () {
        expect(LuhnValidator.isValidCard('1234567890123456'), isFalse);
      });

      test('Valid number with last digit changed fails', () {
        // 4111111111111111 is valid, 4111111111111110 is not
        expect(LuhnValidator.isValidCard('4111111111111110'), isFalse);
      });

      test('Empty string fails', () {
        expect(LuhnValidator.isValidCard(''), isFalse);
      });

      test('Too short (12 digits) fails', () {
        expect(LuhnValidator.isValidCard('411111111111'), isFalse);
      });

      test('Too long (20 digits) fails', () {
        expect(LuhnValidator.isValidCard('41111111111111111111'), isFalse);
      });

      test('Non-digit characters only fails', () {
        expect(LuhnValidator.isValidCard('abcdefghijklmnop'), isFalse);
      });

      test('Sequential 1234567890123 fails', () {
        expect(LuhnValidator.isValidCard('1234567890123'), isFalse);
      });
    });

    group('isValidCard — OCR-normalised input', () {
      test('Handles leading/trailing spaces', () {
        // After non-digit removal, 4111111111111111 should still validate.
        expect(LuhnValidator.isValidCard('  4111111111111111  '), isTrue);
      });
    });
  });
}