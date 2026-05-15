import '../../domain/entities/bank_details.dart';

class BankDetailsModel extends BankDetails {
  const BankDetailsModel({
    super.accountHolderName,
    super.accountNumber,
    super.ifscCode,
    super.bankName,
  });

  factory BankDetailsModel.fromEntity(BankDetails entity) => BankDetailsModel(
        accountHolderName: entity.accountHolderName,
        accountNumber: entity.accountNumber,
        ifscCode: entity.ifscCode,
        bankName: entity.bankName,
      );

  Map<String, dynamic> toJson() => {
        'accountHolderName': accountHolderName,
        'accountNumber': accountNumber,
        'ifscCode': ifscCode,
        'bankName': bankName,
      };

  factory BankDetailsModel.fromJson(Map<String, dynamic> json) =>
      BankDetailsModel(
        accountHolderName: json['accountHolderName'] as String?,
        accountNumber: json['accountNumber'] as String?,
        ifscCode: json['ifscCode'] as String?,
        bankName: json['bankName'] as String?,
      );
}