import 'dart:math' show min;

import '../../features/card_scanner/domain/entities/card_details.dart';
import 'luhn_validator.dart';

/// Parses raw OCR text from a credit/debit card image into structured [CardDetails].
///
/// Extraction strategies (most-to-least confident):
///
/// Card number
///   1. 4-4-4-4 on one line with flexible separators (space/dash/dot/multiple)
///   2. 16 continuous digits on one line
///   3. Amex 4-6-5 on one line
///   4. Only 4-digit tokens anywhere in text → combine consecutive 4 of them
///      (handles ML Kit splitting each embossed group into its own text block)
///   5. All contiguous digit-token concatenations of valid card length
///   All candidates are validated with the Luhn algorithm.
///
/// Expiry date
///   1. Date near a VALID THRU / EXP / EXPIRY label — same line OR next line
///      (HDFC/Visa cards often print "VALID" on one line, "THRU" on the next)
///   2. Standalone MM/YY or MM/YYYY anywhere in the text
///   3. Any isolated 4-digit run interpreted as MMYY
///
/// OCR noise
///   - Digit lines (>40% digit-like chars) → O→0, I→1, S→5, B→8, G→6, Z→2
///   - Name lines → digits 0/1 are reversed back to O/I so that OCR output
///     like "D1L1P KUMAR MALV1YA" is still recognised as a valid name.
class CardParser {
  const CardParser();

  CardDetails parseCard(String rawText) {
    if (rawText.trim().isEmpty) return const CardDetails();

    // Raw lines for name extraction (never normalised to preserve letters).
    final rawLines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // Digit-normalised text/lines for number and expiry extraction.
    final normalizedText = _normalizeDigitLines(rawText);
    final normalizedLines = normalizedText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final cardNumber = _extractCardNumber(normalizedText, normalizedLines);
    final expiryDate = _extractExpiryDate(rawText, rawLines);
    // Name extraction always uses raw lines and internally handles 0/1 noise.
    final cardHolderName = _extractCardHolderName(rawLines);

    return CardDetails(
      cardNumber: cardNumber,
      expiryDate: expiryDate,
      cardHolderName: cardHolderName,
      cardType: _detectCardType(cardNumber),
      isValid: cardNumber != null,
    );
  }

  // ---------------------------------------------------------------------------
  // OCR noise normalisation — digit lines only
  // ---------------------------------------------------------------------------

  /// Applies glyph substitutions only to lines that look like digit sequences
  /// (>40% of characters are digit-like). Alphabetic lines (names, labels) are
  /// left unchanged so that letter content is never destroyed.
  String _normalizeDigitLines(String text) {
    return text.split('\n').map((line) {
      if (line.isEmpty) return line;
      final digitLike = line
          .split('')
          .where((c) => RegExp(r'[0-9OoIilBbGgSsZz ]').hasMatch(c))
          .length;
      if (digitLike / line.length < 0.4) return line;

      return line
          .replaceAll(RegExp(r'[Oo]'), '0')
          .replaceAll(RegExp(r'[Il|]'), '1')
          .replaceAll('S', '5')
          .replaceAll('B', '8')
          .replaceAll('G', '6')
          .replaceAll('Z', '2');
    }).join('\n');
  }

  // ---------------------------------------------------------------------------
  // Card number extraction
  // ---------------------------------------------------------------------------

  String? _extractCardNumber(String text, List<String> lines) {
    return _tryGroupedFormat(text) ??
        _tryContinuousFormat(text) ??
        _tryAmexFormat(text) ??
        _tryFourDigitGroups(text) ??
        _tryAllTokenCombinations(text);
  }

  /// 4-4-4-4 grouped on ONE line, flexible separators (1+ spaces / dash / dot).
  String? _tryGroupedFormat(String text) {
    final pattern =
        RegExp(r'(\d{4})[\s\-\.]+(\d{4})[\s\-\.]+(\d{4})[\s\-\.]+(\d{4})');
    for (final m in pattern.allMatches(text)) {
      final number =
          '${m.group(1)}${m.group(2)}${m.group(3)}${m.group(4)}';
      if (LuhnValidator.isValidCard(number)) return number;
    }
    return null;
  }

  /// 16 consecutive digits with no separator (e.g. "4059880613965034").
  String? _tryContinuousFormat(String text) {
    final pattern = RegExp(r'\b(\d{16})\b');
    for (final m in pattern.allMatches(text)) {
      final number = m.group(1)!;
      if (LuhnValidator.isValidCard(number)) return number;
    }
    return null;
  }

  /// American Express 4-6-5 (e.g. "3782 822463 10005").
  String? _tryAmexFormat(String text) {
    final pattern = RegExp(r'(\d{4})[\s\-]+(\d{6})[\s\-]+(\d{5})');
    for (final m in pattern.allMatches(text)) {
      final number = '${m.group(1)}${m.group(2)}${m.group(3)}';
      if (LuhnValidator.isValidCard(number)) return number;
    }
    return null;
  }

  /// Collects ONLY 4-digit tokens and tries every consecutive window of 4.
  ///
  /// This is the primary fix for cards like HDFC where ML Kit renders each
  /// embossed group on its own line, producing tokens ["4059","8806","1396","5034"].
  /// Limiting to 4-digit tokens also avoids contamination from single-digit
  /// noise (e.g. a decorative "+" logo that OCR may read as "1").
  String? _tryFourDigitGroups(String text) {
    final fourDigit =
        RegExp(r'\b(\d{4})\b').allMatches(text).map((m) => m.group(1)!).toList();

    // Window of 4 consecutive 4-digit tokens → 16-digit card.
    for (int i = 0; i <= fourDigit.length - 4; i++) {
      final candidate = fourDigit[i] + fourDigit[i + 1] +
          fourDigit[i + 2] + fourDigit[i + 3];
      if (LuhnValidator.isValidCard(candidate)) return candidate;
    }
    return null;
  }

  /// Last resort: try every contiguous concatenation of all digit tokens.
  /// Handles cases where OCR merges groups (e.g. "40598806" "1396" "5034").
  String? _tryAllTokenCombinations(String text) {
    final tokens =
        RegExp(r'\d+').allMatches(text).map((m) => m.group(0)!).toList();

    for (int i = 0; i < tokens.length; i++) {
      var candidate = '';
      for (int j = i; j < tokens.length; j++) {
        candidate += tokens[j];
        if (candidate.length > 19) break;
        if (candidate.length >= 13 &&
            LuhnValidator.isValidCard(candidate)) {
          return candidate;
        }
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Expiry date extraction
  // ---------------------------------------------------------------------------

  String? _extractExpiryDate(String rawText, List<String> rawLines) {
    final upper = rawText.toUpperCase();
    final upperLines = rawLines.map((l) => l.toUpperCase()).toList();

    final labelResult = _extractExpiryNearLabel(upper, upperLines);
    if (labelResult != null) return labelResult;

    final separatorResult = _extractExpiryWithSeparator(rawText);
    if (separatorResult != null) return separatorResult;

    return _extractExpiryRunOf4(rawText);
  }

  /// Finds a date adjacent to a common expiry label.
  ///
  /// Handles all three HDFC-style layouts:
  ///   "VALID THRU 01/26"          — same line
  ///   "VALID THRU\n01/26"         — label + date split across lines
  ///   "VALID\nTHRU\n01/26"        — each word on its own line
  ///   "VALID\nTHRU 01/26"         — "THRU" + date on same line
  String? _extractExpiryNearLabel(String upper, List<String> upperLines) {
    // ── Same-line check ──────────────────────────────────────────────────────
    // Covers: "VALID THRU 01/26" and "THRU 01/26"
    final sameLinePattern = RegExp(
      r'(?:VALID\s+THRU?|GOOD\s+THRU?|EXPIRY|EXPIR[EY]S?|EXP\.?|THRU?)'
      r'[\s:]*'
      r'(\d{1,2})\s*[/\-\.]\s*(\d{2,4})',
    );
    final sameMatch = sameLinePattern.firstMatch(upper);
    if (sameMatch != null) {
      final r = _buildExpiry(sameMatch.group(1)!, sameMatch.group(2)!);
      if (r != null) return r;
    }

    // ── Multi-line scan ──────────────────────────────────────────────────────
    // Any line that contains a label keyword → search current + next 3 lines
    // for a date pattern.
    final labelRe = RegExp(
      r'(?:VALID|GOOD|EXPIR|THRU?|EXP)',
    );
    final dateRe = RegExp(r'(\d{1,2})\s*[/\-\.]\s*(\d{2,4})');

    for (int i = 0; i < upperLines.length; i++) {
      if (!labelRe.hasMatch(upperLines[i])) continue;
      final end = min(i + 4, upperLines.length);
      for (int j = i; j < end; j++) {
        final dm = dateRe.firstMatch(upperLines[j]);
        if (dm != null) {
          final r = _buildExpiry(dm.group(1)!, dm.group(2)!);
          if (r != null) return r;
        }
      }
    }

    return null;
  }

  /// Standalone MM/YY or MM/YYYY anywhere in the text (2- and 4-digit years).
  String? _extractExpiryWithSeparator(String text) {
    final pattern = RegExp(r'\b(0?[1-9]|1[0-2])\s*[/\-\.]\s*(2\d{1,3})\b');
    for (final m in pattern.allMatches(text)) {
      final r = _buildExpiry(m.group(1)!, m.group(2)!);
      if (r != null) return r;
    }
    return null;
  }

  /// Fallback: interpret any isolated 4-digit run as MMYY.
  String? _extractExpiryRunOf4(String text) {
    final pattern = RegExp(r'(?<!\d)(\d{2})(\d{2})(?!\d)');
    for (final m in pattern.allMatches(text)) {
      final r = _buildExpiry(m.group(1)!, m.group(2)!);
      if (r != null) return r;
    }
    return null;
  }

  /// Validates month/year and returns canonical "MM/YY", or null if invalid.
  String? _buildExpiry(String month, String year) {
    final mm = int.tryParse(month.trim());
    if (mm == null || mm < 1 || mm > 12) return null;

    var yy = year.trim();
    if (yy.length == 4) yy = yy.substring(2);

    final yInt = int.tryParse(yy);
    if (yInt == null) return null;

    final currentYear = DateTime.now().year % 100;
    if (yInt < currentYear - 5) return null;

    return '${month.trim().padLeft(2, '0')}/$yy';
  }

  // ---------------------------------------------------------------------------
  // Cardholder name extraction
  // ---------------------------------------------------------------------------

  static const _excludedKeywords = {
    'VISA', 'MASTERCARD', 'MAESTRO', 'RUPAY', 'AMEX',
    'AMERICAN', 'EXPRESS', 'DISCOVER', 'UNIONPAY', 'JCB',
    'VALID', 'THRU', 'GOOD', 'MEMBER', 'SINCE', 'MONTH', 'YEAR',
    'DEBIT', 'CREDIT', 'CARD', 'BANK', 'BALANCE', 'REWARDS',
    'PLATINUM', 'GOLD', 'CLASSIC', 'SIGNATURE', 'WORLD', 'EASYSHOP',
    'INTERNATIONAL', 'CONTACTLESS', 'PREPAID', 'CORPORATE', 'SMARTBUY',
  };

  String? _extractCardHolderName(List<String> lines) {
    // Strategy 1: explicit label prefix.
    for (final line in lines) {
      final m = RegExp(
        r'^(?:NAME|CARD\s*HOLDER|CARDHOLDER)[:\s]+([A-Za-z\s\.]+)$',
        caseSensitive: false,
      ).firstMatch(line);
      if (m != null) {
        final name = m.group(1)!.trim();
        if (_isValidName(name)) return name.toUpperCase();
      }
    }

    // Strategy 2: heuristic — find a line that looks like a proper name.
    //
    // OCR commonly substitutes:
    //   'I' → '1'  (e.g. "DILIP" → "D1L1P", "MALVIYA" → "MALV1YA")
    //   'O' → '0'
    // We reverse these substitutions on a line BEFORE checking it as a name.
    // The reversal is only applied when the line is <40% actual digits.
    for (final line in lines) {
      final denoised = _denoiseNameLine(line);
      if (denoised == null) continue;

      // Must be only letters, spaces, dots, hyphens after denoising.
      if (!RegExp(r'^[A-Za-z\s\.\-]+$').hasMatch(denoised)) continue;

      final words = denoised.trim().split(RegExp(r'\s+'));
      if (words.length < 2) continue;
      if (!words.every((w) => w.isNotEmpty && RegExp(r'^[A-Za-z]').hasMatch(w))) {
        continue;
      }

      final upper = denoised.toUpperCase();
      if (_excludedKeywords.any((kw) => upper.contains(kw))) continue;
      if (!_isValidName(denoised)) continue;

      return denoised.trim().toUpperCase();
    }

    return null;
  }

  /// Returns the line with OCR digit-substitutions reversed (0→O, 1→I),
  /// but only when the line is predominantly alphabetic (< 40% real digits).
  ///
  /// Returns null if the line is too digit-heavy to be a name.
  String? _denoiseNameLine(String line) {
    if (line.isEmpty) return null;

    // Count genuine digit characters (not including letters that OCR turned into digits).
    // We compare the raw line's digit ratio to decide whether to reverse.
    final realDigits =
        line.split('').where((c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57).length;

    // If >40% of characters are actual digits, this is a number line, not a name.
    if (realDigits / line.length > 0.40) return null;

    // Reverse digit→letter OCR substitutions.
    return line.replaceAll('0', 'O').replaceAll('1', 'I');
  }

  bool _isValidName(String name) {
    if (name.length < 4 || name.length > 50) return false;
    return name.trim().split(RegExp(r'\s+')).length >= 2;
  }

  // ---------------------------------------------------------------------------
  // Card type detection from BIN
  // ---------------------------------------------------------------------------

  CardType _detectCardType(String? cardNumber) {
    if (cardNumber == null || cardNumber.isEmpty) return CardType.unknown;
    final num = cardNumber.replaceAll(RegExp(r'\D'), '');
    if (num.isEmpty) return CardType.unknown;

    if (num.startsWith('4')) return CardType.visa;

    if (num.length >= 2) {
      final p2 = int.tryParse(num.substring(0, 2)) ?? 0;
      if (p2 >= 51 && p2 <= 55) return CardType.mastercard;
    }
    if (num.length >= 4) {
      final p4 = int.tryParse(num.substring(0, 4)) ?? 0;
      if (p4 >= 2221 && p4 <= 2720) return CardType.mastercard;
    }

    if (num.startsWith('34') || num.startsWith('37')) return CardType.amex;

    if (num.startsWith('60') || num.startsWith('6521') ||
        num.startsWith('6522') || num.startsWith('6110')) {
      return CardType.rupay;
    }

    if (num.startsWith('6304') || num.startsWith('6759') ||
        num.startsWith('6761') || num.startsWith('6762') ||
        num.startsWith('6763')) {
      return CardType.maestro;
    }

    return CardType.unknown;
  }
}