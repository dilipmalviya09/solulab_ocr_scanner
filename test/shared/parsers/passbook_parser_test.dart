import 'package:flutter_test/flutter_test.dart';
import 'package:solulab_scanner/shared/parsers/passbook_parser.dart';

void main() {
  const parser = PassbookParser();

  group('PassbookParser.parsePassbook', () {
    // ── IFSC extraction ────────────────────────────────────────────────────

    group('IFSC code extraction', () {
      test('Extracts bare IFSC code SBIN0001234', () {
        const raw = 'Account No: 123456789012\nIFSC SBIN0001234\nRAHUL SHARMA';
        final result = parser.parsePassbook(raw);
        expect(result.ifscCode, equals('SBIN0001234'));
      });

      test('Extracts IFSC near label', () {
        const raw = 'IFSC Code: HDFC0004321\nAccount: 987654321098';
        final result = parser.parsePassbook(raw);
        expect(result.ifscCode, equals('HDFC0004321'));
      });

      test('Extracts ICICI IFSC code', () {
        const raw = 'Name: PRIYA VERMA\nAcc No: 123456789012\nIFSC: ICIC0001234';
        final result = parser.parsePassbook(raw);
        expect(result.ifscCode, equals('ICIC0001234'));
      });

      test('Returns null when no IFSC present', () {
        const raw = 'Name: JOHN DOE\nAccount: 123456789012';
        final result = parser.parsePassbook(raw);
        expect(result.ifscCode, isNull);
      });

      test('Does not match invalid IFSC (wrong length)', () {
        const raw = 'IFSC: SBIN001234'; // only 10 chars, missing one digit
        final result = parser.parsePassbook(raw);
        expect(result.ifscCode, isNull);
      });
    });

    // ── Account number extraction ──────────────────────────────────────────

    group('account number extraction', () {
      test('Extracts labelled account number', () {
        const raw = 'Account No: 123456789012\nIFSC SBIN0001234\nRAHUL SHARMA';
        final result = parser.parsePassbook(raw);
        expect(result.accountNumber, equals('123456789012'));
      });

      test('Extracts A/C No format', () {
        const raw = 'A/C No. 987654321098765\nName: SITA RAM';
        final result = parser.parsePassbook(raw);
        expect(result.accountNumber, equals('987654321098765'));
      });

      test('Excludes mobile numbers (10 digits starting 6-9)', () {
        const raw =
            'Contact: 9876543210\nAccount Number: 11223344556677\nIFSC AXIS0001234';
        final result = parser.parsePassbook(raw);
        // Mobile number (9876543210) should be excluded
        expect(result.accountNumber, equals('11223344556677'));
      });

      test('Excludes 6-digit PIN codes', () {
        const raw = 'PIN: 110001\nAccount: 112233445566\nIFSC PUNB0123456';
        final result = parser.parsePassbook(raw);
        expect(result.accountNumber, equals('112233445566'));
      });

      test('Returns null when no account number present', () {
        const raw = 'Name: JOHN DOE\nBranch: New Delhi';
        final result = parser.parsePassbook(raw);
        expect(result.accountNumber, isNull);
      });
    });

    // ── Account holder name extraction ─────────────────────────────────────

    group('account holder name extraction', () {
      test('Extracts name after Name: label', () {
        const raw = 'Name: Rahul Sharma\nAccount: 123456789012\nIFSC SBIN0001234';
        final result = parser.parsePassbook(raw);
        expect(result.accountHolderName, isNotNull);
        expect(result.accountHolderName!.toLowerCase().contains('rahul'),
            isTrue);
      });

      test('Extracts all-caps name line', () {
        const raw = 'PRIYA VERMA\n123456789012\nIFSC HDFC0004321';
        final result = parser.parsePassbook(raw);
        expect(result.accountHolderName, isNotNull);
        expect(result.accountHolderName, equals('PRIYA VERMA'));
      });

      test('Does not extract ACCOUNT BALANCE as a name', () {
        const raw = 'ACCOUNT BALANCE\n123456789012';
        final result = parser.parsePassbook(raw);
        // "ACCOUNT BALANCE" contains the keyword BALANCE, should be excluded
        expect(result.accountHolderName, isNull);
      });

      test('Returns null when no name can be identified', () {
        const raw = '123456789012\nSBIN0001234\n2024-01-15';
        final result = parser.parsePassbook(raw);
        expect(result.accountHolderName, isNull);
      });
    });

    // ── Bank name extraction ───────────────────────────────────────────────

    group('bank name extraction', () {
      test('Detects State Bank of India', () {
        const raw = 'STATE BANK OF INDIA\nSBIN0001234\n123456789012\nRAHUL KUMAR';
        final result = parser.parsePassbook(raw);
        expect(result.bankName, equals('State Bank of India'));
      });

      test('Detects HDFC from HDFC keyword', () {
        const raw = 'HDFC BANK LIMITED\nHDFC0004321\n987654321098\nANITA SINGH';
        final result = parser.parsePassbook(raw);
        expect(result.bankName, equals('HDFC Bank'));
      });

      test('Returns null for unknown bank', () {
        const raw = 'SOME REGIONAL BANK\n123456789012\nMOHAN LAL';
        final result = parser.parsePassbook(raw);
        expect(result.bankName, isNull);
      });
    });

    // ── Combined / integration tests ───────────────────────────────────────

    group('full passbook text parsing', () {
      test('Parses complete passbook header correctly', () {
        const raw = '''
STATE BANK OF INDIA
BRANCH: CONNAUGHT PLACE, NEW DELHI

Name: RAMESH KUMAR
A/C No: 32145678901234
IFSC Code: SBIN0001234
MICR: 110002345
''';
        final result = parser.parsePassbook(raw);
        expect(result.accountNumber, equals('32145678901234'));
        expect(result.ifscCode, equals('SBIN0001234'));
        expect(result.bankName, equals('State Bank of India'));
        expect(result.accountHolderName, isNotNull);
      });

      test('hasAnyData is true when at least one field found', () {
        const raw = 'IFSC SBIN0001234';
        final result = parser.parsePassbook(raw);
        expect(result.hasAnyData, isTrue);
      });

      test('hasAnyData is false for empty/noise-only input', () {
        const raw = '--- --- ---\n2024-01-15';
        final result = parser.parsePassbook(raw);
        expect(result.hasAnyData, isFalse);
      });
    });

    // ── Masked account number ──────────────────────────────────────────────

    group('maskedAccountNumber', () {
      test('Shows only last 4 digits', () {
        const raw = 'Account No: 123456789012\nIFSC SBIN0001234';
        final result = parser.parsePassbook(raw);
        expect(result.maskedAccountNumber.endsWith('9012'), isTrue);
      });
    });
  });
}