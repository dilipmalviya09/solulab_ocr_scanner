/// Validates a card number using the Luhn algorithm (ISO/IEC 7812).
///
/// Algorithm:
///   1. Strip all non-digit characters.
///   2. Starting from the rightmost digit, double every second digit.
///   3. If the doubled value exceeds 9, subtract 9 from it.
///   4. Sum all (possibly doubled) digits.
///   5. The card is valid when the total modulo 10 equals zero.
class LuhnValidator {
  LuhnValidator._();

  static bool isValidCard(String cardNumber) {
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');

    if (digits.length < 13 || digits.length > 19) return false;

    // Reject degenerate patterns — no real card has every digit identical.
    if (RegExp(r'^(\d)\1+$').hasMatch(digits)) return false;

    int sum = 0;
    bool shouldDouble = false;

    // Process digits right-to-left.
    for (int i = digits.length - 1; i >= 0; i--) {
      int digit = int.parse(digits[i]);

      if (shouldDouble) {
        digit *= 2;
        // Equivalent to summing the two decimal digits of the doubled value.
        if (digit > 9) digit -= 9;
      }

      sum += digit;
      shouldDouble = !shouldDouble;
    }

    return sum % 10 == 0;
  }
}