import 'package:flutter_test/flutter_test.dart';
import 'package:solulab_scanner/features/card_scanner/domain/entities/card_details.dart';
import 'package:solulab_scanner/shared/parsers/card_parser.dart';

void main() {
  const parser = CardParser();

  group('CardParser.parseCard', () {
    // ── Card number extraction ──────────────────────────────────────────────

    group('card number — grouped format', () {
      test('Extracts 4-4-4-4 space-separated number', () {
        const raw = '4111 1111 1111 1111\n12/26\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('4111111111111111'));
      });

      test('Extracts 4-4-4-4 dash-separated number', () {
        const raw = '4111-1111-1111-1111\n12/26';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('4111111111111111'));
      });

      test('Extracts Amex 4-6-5 format', () {
        const raw = '3782 822463 10005\n05/27\nJANE SMITH';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('378282246310005'));
      });

      // ML Kit often puts each 4-digit group on its own line.
      test('Extracts card number when each group is on a separate line', () {
        const raw = '4111\n1111\n1111\n1111\n12/26\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('4111111111111111'));
        expect(result.isValid, isTrue);
      });

      test('Extracts card number with double-space separator', () {
        const raw = '4111  1111  1111  1111\n12/26';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('4111111111111111'));
      });
    });

    group('card number — OCR noise correction', () {
      test('Accepts continuous 16-digit Luhn-valid number', () {
        const raw = 'Card: 4012888888881881';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('4012888888881881'));
        expect(result.isValid, isTrue);
      });

      test('Extracts HDFC-style card with each group on separate line', () {
        // Simulates ML Kit output where each embossed 4-digit group is its
        // own text block — the primary real-world failure mode.
        const raw = '4059\n8806\n1396\n5034\nVALID\nTHRU\n01/26\nDILIP KUMAR MALVIYA';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('4059880613965034'));
        expect(result.isValid, isTrue);
        expect(result.cardType, CardType.visa);
      });

      test('Handles "+" design element between card groups', () {
        // SmartBUY logo adds a "+" between the 2nd and 3rd group.
        const raw = '4059 8806 + 1396 5034\n01/26\nDILIP KUMAR MALVIYA';
        final result = parser.parseCard(raw);
        expect(result.cardNumber, equals('4059880613965034'));
        expect(result.isValid, isTrue);
      });
    });

    group('card number — invalid / no number', () {
      test('Returns null cardNumber for random digits', () {
        const raw = 'No card here 1234 5678 9012 3456'; // fails Luhn
        final result = parser.parseCard(raw);
        expect(result.cardNumber, isNull);
      });

      test('Returns empty CardDetails for empty input', () {
        final result = parser.parseCard('');
        expect(result.hasAnyData, isFalse);
      });
    });

    // ── Expiry date extraction ─────────────────────────────────────────────

    group('expiry date', () {
      test('Extracts MM/YY format', () {
        const raw = '4111 1111 1111 1111\n12/26\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, equals('12/26'));
      });

      test('Extracts near VALID THRU label — same line', () {
        const raw = '4111 1111 1111 1111\nVALID THRU 09/28\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, equals('09/28'));
      });

      // ML Kit often puts "VALID THRU" on one line and the date on the next.
      test('Extracts when VALID THRU label and date are on separate lines', () {
        const raw = '4111 1111 1111 1111\nVALID THRU\n09/28\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, equals('09/28'));
      });

      test('Extracts 4-digit year MM/YYYY format', () {
        const raw = '4111 1111 1111 1111\n08/2027\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, equals('08/27'));
      });

      test('Extracts MM-YY format', () {
        const raw = '4111 1111 1111 1111\n08-27';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, equals('08/27'));
      });

      test('Returns null for no valid expiry', () {
        const raw = '4111 1111 1111 1111\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, isNull);
      });

      test('Rejects invalid month 13', () {
        const raw = '4111 1111 1111 1111\n13/26';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, isNull);
      });

      // HDFC cards often print "VALID" on one line and "THRU" on the next.
      test('Extracts expiry when VALID and THRU are on separate lines', () {
        const raw = '4059 8806 1396 5034\nVALID\nTHRU\n01/26\nDILIP KUMAR MALVIYA';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, equals('01/26'));
      });

      test('Extracts expiry when THRU is on its own line above the date', () {
        const raw = '4059 8806 1396 5034\nTHRU 01/26\nDILIP KUMAR MALVIYA';
        final result = parser.parseCard(raw);
        expect(result.expiryDate, equals('01/26'));
      });
    });

    // ── Cardholder name extraction ─────────────────────────────────────────

    group('cardholder name', () {
      test('Extracts two-word name from dedicated line', () {
        const raw = '4111 1111 1111 1111\n12/26\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.cardHolderName, isNotNull);
        expect(result.cardHolderName!.contains('JOHN'), isTrue);
      });

      test('Extracts name with NAME: label', () {
        const raw = '4111 1111 1111 1111\n12/26\nNAME: ALICE SHARMA';
        final result = parser.parseCard(raw);
        expect(result.cardHolderName, isNotNull);
        expect(result.cardHolderName!.toUpperCase().contains('ALICE'), isTrue);
      });

      test('Does not treat VISA as a name', () {
        const raw = '4111 1111 1111 1111\n12/26\nVISA';
        final result = parser.parseCard(raw);
        // "VISA" alone is not a valid 2-word name and is excluded
        expect(result.cardHolderName, isNull);
      });

      test('Returns null when only card data is present', () {
        const raw = '4111 1111 1111 1111\n12/26';
        final result = parser.parseCard(raw);
        expect(result.cardHolderName, isNull);
      });

      // ML Kit frequently substitutes 'I' → '1' in embossed names.
      test('Extracts name when OCR substitutes I→1 (e.g. D1L1P → DILIP)', () {
        const raw = '4059 8806 1396 5034\n01/26\nD1L1P KUMAR MALV1YA';
        final result = parser.parseCard(raw);
        expect(result.cardHolderName, isNotNull);
        expect(result.cardHolderName, equals('DILIP KUMAR MALVIYA'));
      });

      test('Extracts 3-word name without OCR noise', () {
        const raw = '4111 1111 1111 1111\n12/26\nDILIP KUMAR MALVIYA';
        final result = parser.parseCard(raw);
        expect(result.cardHolderName, equals('DILIP KUMAR MALVIYA'));
      });
    });

    // ── Card type detection ────────────────────────────────────────────────

    group('card type detection', () {
      test('Detects Visa from prefix 4', () {
        const raw = '4111 1111 1111 1111\n12/26\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.cardType, equals(CardType.visa));
      });

      test('Detects Mastercard from prefix 5', () {
        const raw = '5500 0055 5555 5559\n12/26\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.cardType, equals(CardType.mastercard));
      });

      test('Detects Amex from prefix 37', () {
        const raw = '3782 822463 10005\n12/26\nJOHN DOE';
        final result = parser.parseCard(raw);
        expect(result.cardType, equals(CardType.amex));
      });

      test('Returns unknown for unknown prefix', () {
        final result = parser.parseCard('');
        expect(result.cardType, equals(CardType.unknown));
      });
    });

    // ── Luhn validity ──────────────────────────────────────────────────────

    group('Luhn validity flag', () {
      test('isValid is true for Luhn-valid card', () {
        const raw = '4111 1111 1111 1111\n12/26';
        final result = parser.parseCard(raw);
        expect(result.isValid, isTrue);
      });

      test('isValid is false when no card number found', () {
        const raw = 'No card numbers here';
        final result = parser.parseCard(raw);
        expect(result.isValid, isFalse);
      });
    });

    // ── Masked number ──────────────────────────────────────────────────────

    group('maskedCardNumber', () {
      test('Shows last 4 digits only', () {
        const raw = '4111 1111 1111 1111\n12/26';
        final result = parser.parseCard(raw);
        expect(result.maskedCardNumber, equals('•••• •••• •••• 1111'));
      });

      test('Returns placeholder when no card number', () {
        const details = CardDetails();
        expect(details.maskedCardNumber, equals('•••• •••• •••• ••••'));
      });
    });
  });
}