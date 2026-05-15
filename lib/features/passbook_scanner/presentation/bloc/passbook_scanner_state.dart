import 'package:equatable/equatable.dart';
import '../../domain/entities/bank_details.dart';

abstract class PassbookScannerState extends Equatable {
  const PassbookScannerState();

  @override
  List<Object?> get props => [];
}

class PassbookScannerInitial extends PassbookScannerState {
  const PassbookScannerInitial();
}

class PassbookScannerLoading extends PassbookScannerState {
  const PassbookScannerLoading();
}

class PassbookScannerSuccess extends PassbookScannerState {
  const PassbookScannerSuccess({
    required this.bankDetails,
    required this.imagePath,
  });

  final BankDetails bankDetails;
  final String imagePath;

  @override
  List<Object?> get props => [bankDetails, imagePath];
}

class PassbookScannerError extends PassbookScannerState {
  const PassbookScannerError({required this.message});

  final String message;

  @override
  List<Object> get props => [message];
}

class PassbookScannerNoDataFound extends PassbookScannerState {
  const PassbookScannerNoDataFound({required this.imagePath});

  final String imagePath;

  @override
  List<Object> get props => [imagePath];
}