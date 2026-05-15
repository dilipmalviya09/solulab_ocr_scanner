import 'package:equatable/equatable.dart';

/// Domain entity representing extracted bank/passbook information.
class BankDetails extends Equatable {
  const BankDetails({
    this.accountHolderName,
    this.accountNumber,
    this.ifscCode,
    this.bankName,
  });

  final String? accountHolderName;
  final String? accountNumber;
  final String? ifscCode;
  final String? bankName;

  bool get hasAnyData =>
      accountHolderName != null ||
      accountNumber != null ||
      ifscCode != null ||
      bankName != null;

  /// Returns masked account number, revealing only last 4 digits.
  String get maskedAccountNumber {
    if (accountNumber == null || accountNumber!.length < 4) {
      return '•' * (accountNumber?.length ?? 10);
    }
    final last4 = accountNumber!.substring(accountNumber!.length - 4);
    final masked = '•' * (accountNumber!.length - 4);
    return '$masked$last4';
  }

  @override
  List<Object?> get props => [
        accountHolderName,
        accountNumber,
        ifscCode,
        bankName,
      ];

  @override
  String toString() => 'BankDetails('
      'accountHolderName: $accountHolderName, '
      'accountNumber: $accountNumber, '
      'ifscCode: $ifscCode, '
      'bankName: $bankName)';
}