import 'package:equatable/equatable.dart';

enum CardType { visa, mastercard, amex, rupay, maestro, unknown }

extension CardTypeExtension on CardType {
  String get displayName {
    switch (this) {
      case CardType.visa:
        return 'Visa';
      case CardType.mastercard:
        return 'Mastercard';
      case CardType.amex:
        return 'American Express';
      case CardType.rupay:
        return 'RuPay';
      case CardType.maestro:
        return 'Maestro';
      case CardType.unknown:
        return 'Unknown';
    }
  }

  String get iconAsset {
    switch (this) {
      case CardType.visa:
        return 'VISA';
      case CardType.mastercard:
        return 'MC';
      case CardType.amex:
        return 'AMEX';
      case CardType.rupay:
        return 'RUPAY';
      case CardType.maestro:
        return 'MAESTRO';
      case CardType.unknown:
        return '';
    }
  }
}

/// Domain entity representing the extracted card information.
class CardDetails extends Equatable {
  const CardDetails({
    this.cardNumber,
    this.expiryDate,
    this.cardHolderName,
    this.cardType = CardType.unknown,
    this.isValid = false,
  });

  final String? cardNumber;
  final String? expiryDate;
  final String? cardHolderName;
  final CardType cardType;
  final bool isValid;

  bool get hasAnyData =>
      cardNumber != null || expiryDate != null || cardHolderName != null;

  /// Returns the card number masked as "XXXX XXXX XXXX 1234".
  String get maskedCardNumber {
    if (cardNumber == null || cardNumber!.length < 4) return '•••• •••• •••• ••••';
    final digits = cardNumber!.replaceAll(RegExp(r'\D'), '');
    final last4 = digits.substring(digits.length - 4);
    return '•••• •••• •••• $last4';
  }

  /// Returns digits formatted as groups: "4111 1111 1111 1111"
  String get formattedCardNumber {
    if (cardNumber == null) return '';
    final digits = cardNumber!.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  List<Object?> get props => [
        cardNumber,
        expiryDate,
        cardHolderName,
        cardType,
        isValid,
      ];

  @override
  String toString() => 'CardDetails('
      'cardNumber: $cardNumber, '
      'expiryDate: $expiryDate, '
      'cardHolderName: $cardHolderName, '
      'cardType: $cardType, '
      'isValid: $isValid)';
}