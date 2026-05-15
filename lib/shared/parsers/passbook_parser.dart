import '../../features/passbook_scanner/domain/entities/bank_details.dart';

/// Parses raw OCR text from a bank passbook or statement into [BankDetails].
///
/// Design decisions:
/// - IFSC detection uses the strict official pattern: 4 alpha + '0' + 6 alnum.
/// - Account number disambiguation: prefer labelled numbers, then apply
///   length/context heuristics to filter out phone numbers, pin codes, etc.
/// - Name extraction: prefer labelled lines, then fall back to all-caps runs
///   (standard passbook header style).
/// - OCR noise normalisation is applied globally before parsing.
class PassbookParser {
  const PassbookParser();

  BankDetails parsePassbook(String rawText) {
    if (rawText.trim().isEmpty) return const BankDetails();

    final cleaned = _normalizeOcrText(rawText);
    final lines = cleaned
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final ifscCode = _extractIfscCode(cleaned);
    final accountNumber = _extractAccountNumber(cleaned, lines, ifscCode);
    final accountHolderName = _extractAccountHolderName(lines, accountNumber);
    final bankName = _extractBankName(lines);

    return BankDetails(
      accountHolderName: accountHolderName,
      accountNumber: accountNumber,
      ifscCode: ifscCode,
      bankName: bankName,
    );
  }

  // ---------------------------------------------------------------------------
  // OCR noise normalisation
  // ---------------------------------------------------------------------------

  /// Fixes glyph substitutions that are common in bank document OCR.
  String _normalizeOcrText(String text) {
    return text
        // Vertical bar misread as I
        .replaceAll('|', 'I')
        // Backtick / grave accent misread as apostrophe
        .replaceAll('`', "'")
        // Normalise line endings
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
  }

  // ---------------------------------------------------------------------------
  // IFSC code extraction
  // ---------------------------------------------------------------------------

  /// Official IFSC format: [A-Z]{4} 0 [A-Z0-9]{6}  (total 11 chars, case-insensitive from OCR).
  String? _extractIfscCode(String text) {
    // Uppercase the entire text so that lowercase OCR output still matches.
    final upper = text.toUpperCase();

    // First try: look near a label.
    final labelledPattern = RegExp(
      r'(?:IFSC|IFS\s*CODE|IFSC\s*CODE)[:\s]*([A-Z]{4}0[A-Z0-9]{6})',
    );
    final labelledMatch = labelledPattern.firstMatch(upper);
    if (labelledMatch != null) return labelledMatch.group(1);

    // Fallback: bare IFSC pattern anywhere in text.
    final barePattern = RegExp(r'\b([A-Z]{4}0[A-Z0-9]{6})\b');
    final bareMatch = barePattern.firstMatch(upper);
    return bareMatch?.group(1);
  }

  // ---------------------------------------------------------------------------
  // Account number extraction
  // ---------------------------------------------------------------------------

  String? _extractAccountNumber(
      String text, List<String> lines, String? ifscCode) {
    // Strategy 1: Labelled account number — most reliable.
    final labelled = _extractLabelledAccountNumber(text);
    if (labelled != null) return labelled;

    // Strategy 2: Collect all digit-only runs in the expected length range,
    //             then score and pick the best candidate.
    final candidates = _collectAccountCandidates(text, ifscCode);
    if (candidates.isEmpty) return null;

    // Prefer longer numbers (Indian account numbers tend to be 11–16 digits).
    candidates.sort((a, b) => b.length.compareTo(a.length));
    return candidates.first;
  }

  String? _extractLabelledAccountNumber(String text) {
    final patterns = [
      // "A/C No. 123456789012"
      RegExp(
        r'(?:A/?C\.?\s*(?:No\.?|Number|Num\.?)|Account\s*(?:No\.?|Number|Num\.?))\s*[:\-]?\s*(\d{9,18})',
        caseSensitive: false,
      ),
      // "Savings A/C 123456789"
      RegExp(
        r'(?:Savings|Current|SB|CA|NRE|NRO)\s*(?:A/?C)?\s*(?:No\.?)?\s*[:\-]?\s*(\d{9,18})',
        caseSensitive: false,
      ),
      // "Account: 123456789012"
      RegExp(
        r'Account\s*[:\-]\s*(\d{9,18})',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final m = pattern.firstMatch(text);
      if (m != null) return m.group(1);
    }
    return null;
  }

  List<String> _collectAccountCandidates(String text, String? ifscCode) {
    final digitRuns = RegExp(r'\b(\d{9,18})\b');
    final candidates = <String>[];

    for (final m in digitRuns.allMatches(text)) {
      final num = m.group(1)!;

      // Exclude the IFSC numeric portion if present.
      if (ifscCode != null && ifscCode.contains(num)) continue;

      // Exclude Indian mobile numbers (10 digits, starting 6–9).
      if (num.length == 10 && RegExp(r'^[6-9]').hasMatch(num)) continue;

      // Exclude PIN codes (6 digits).
      if (num.length == 6) continue;

      // Exclude years / amounts that are suspiciously short.
      if (num.length < 9) continue;

      // Exclude runs of identical digits (e.g., 0000000000).
      if (RegExp(r'^(\d)\1+$').hasMatch(num)) continue;

      candidates.add(num);
    }

    return candidates;
  }

  // ---------------------------------------------------------------------------
  // Account holder name extraction
  // ---------------------------------------------------------------------------

  String? _extractAccountHolderName(
      List<String> lines, String? accountNumber) {
    // Strategy 1: Labelled name line.
    final labelled = _extractLabelledName(lines);
    if (labelled != null) return labelled;

    // Strategy 2: All-caps line that looks like a name (common in passbook headers).
    return _extractCapsName(lines, accountNumber);
  }

  String? _extractLabelledName(List<String> lines) {
    final labelPattern = RegExp(
      r'^(?:Name|Account\s*Holder|A/?C\s*Holder|Customer\s*Name|Depositor)\s*[:\-]\s*(.+)$',
      caseSensitive: false,
    );

    for (final line in lines) {
      final m = labelPattern.firstMatch(line);
      if (m != null) {
        final name = m.group(1)!.trim();
        if (_isPlausibleName(name)) return _titleCase(name);
      }
    }
    return null;
  }

  String? _extractCapsName(List<String> lines, String? accountNumber) {
    for (final line in lines) {
      // Must not contain digits.
      if (RegExp(r'\d').hasMatch(line)) continue;
      // Must be reasonably short (names are not paragraphs).
      if (line.length < 5 || line.length > 60) continue;
      // Must contain only uppercase letters, spaces, dots, hyphens.
      if (!RegExp(r'^[A-Z][A-Z\s\.\-]+$').hasMatch(line)) continue;

      final words = line.trim().split(RegExp(r'\s+'));
      // At least 2 words (first + last name).
      if (words.length < 2) continue;
      // Each word must be a plausible name token.
      if (!words.every((w) => w.length >= 1 && RegExp(r'^[A-Z]').hasMatch(w))) {
        continue;
      }

      // Exclude known non-name headers.
      if (_isBankKeyword(line)) continue;

      return line.trim();
    }
    return null;
  }

  bool _isPlausibleName(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length < 1) return false;
    return words.every((w) => RegExp(r'^[A-Za-z\.\-]+$').hasMatch(w));
  }

  static const _bankKeywords = {
    'BRANCH', 'BANK', 'PASSBOOK', 'STATEMENT', 'ACCOUNT',
    'SAVINGS', 'CURRENT', 'TRANSACTION', 'BALANCE', 'DATE',
    'DEBIT', 'CREDIT', 'DEPOSIT', 'WITHDRAW', 'TRANSFER',
    'PARTICULARS', 'NARRATION', 'CHEQUE', 'IFSC', 'MICR',
  };

  bool _isBankKeyword(String line) {
    final upper = line.toUpperCase();
    return _bankKeywords.any((kw) => upper.contains(kw));
  }

  String _titleCase(String s) {
    return s
        .toLowerCase()
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  // ---------------------------------------------------------------------------
  // Bank name extraction
  // ---------------------------------------------------------------------------

  static const _knownBanks = {
    'STATE BANK': 'State Bank of India',
    'SBI': 'State Bank of India',
    'HDFC': 'HDFC Bank',
    'ICICI': 'ICICI Bank',
    'AXIS': 'Axis Bank',
    'PUNJAB NATIONAL': 'Punjab National Bank',
    'PNB': 'Punjab National Bank',
    'BANK OF BARODA': 'Bank of Baroda',
    'BOB': 'Bank of Baroda',
    'CANARA': 'Canara Bank',
    'UNION BANK': 'Union Bank of India',
    'KOTAK': 'Kotak Mahindra Bank',
    'YES BANK': 'Yes Bank',
    'INDUSIND': 'IndusInd Bank',
    'FEDERAL': 'Federal Bank',
    'IDBI': 'IDBI Bank',
    'INDIAN BANK': 'Indian Bank',
    'CENTRAL BANK': 'Central Bank of India',
  };

  String? _extractBankName(List<String> lines) {
    final combined = lines.join(' ').toUpperCase();
    for (final entry in _knownBanks.entries) {
      if (combined.contains(entry.key)) return entry.value;
    }
    return null;
  }
}