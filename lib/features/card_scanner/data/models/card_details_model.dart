import '../../domain/entities/card_details.dart';

/// Data model extending [CardDetails] with serialization support.
/// Kept thin — all parsing logic lives in [CardParser].
class CardDetailsModel extends CardDetails {
  const CardDetailsModel({
    super.cardNumber,
    super.expiryDate,
    super.cardHolderName,
    super.cardType,
    super.isValid,
  });

  factory CardDetailsModel.fromEntity(CardDetails entity) => CardDetailsModel(
        cardNumber: entity.cardNumber,
        expiryDate: entity.expiryDate,
        cardHolderName: entity.cardHolderName,
        cardType: entity.cardType,
        isValid: entity.isValid,
      );

  Map<String, dynamic> toJson() => {
        'cardNumber': cardNumber,
        'expiryDate': expiryDate,
        'cardHolderName': cardHolderName,
        'cardType': cardType.name,
        'isValid': isValid,
      };

  factory CardDetailsModel.fromJson(Map<String, dynamic> json) =>
      CardDetailsModel(
        cardNumber: json['cardNumber'] as String?,
        expiryDate: json['expiryDate'] as String?,
        cardHolderName: json['cardHolderName'] as String?,
        cardType: CardType.values.firstWhere(
          (t) => t.name == json['cardType'],
          orElse: () => CardType.unknown,
        ),
        isValid: json['isValid'] as bool? ?? false,
      );
}