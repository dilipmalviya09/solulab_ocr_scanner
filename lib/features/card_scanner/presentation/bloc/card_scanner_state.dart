import 'package:equatable/equatable.dart';
import '../../domain/entities/card_details.dart';

abstract class CardScannerState extends Equatable {
  const CardScannerState();

  @override
  List<Object?> get props => [];
}

/// The initial idle state before any scan is attempted.
class CardScannerInitial extends CardScannerState {
  const CardScannerInitial();
}

/// OCR + parsing is in progress.
class CardScannerLoading extends CardScannerState {
  const CardScannerLoading();
}

/// Scan succeeded and card details are available.
class CardScannerSuccess extends CardScannerState {
  const CardScannerSuccess({
    required this.cardDetails,
    required this.imagePath,
  });

  final CardDetails cardDetails;
  final String imagePath;

  @override
  List<Object?> get props => [cardDetails, imagePath];
}

/// OCR or parsing failed.
class CardScannerError extends CardScannerState {
  const CardScannerError({required this.message});

  final String message;

  @override
  List<Object> get props => [message];
}

/// Image was selected but no recognisable card data was found.
class CardScannerNoDataFound extends CardScannerState {
  const CardScannerNoDataFound({required this.imagePath});

  final String imagePath;

  @override
  List<Object> get props => [imagePath];
}