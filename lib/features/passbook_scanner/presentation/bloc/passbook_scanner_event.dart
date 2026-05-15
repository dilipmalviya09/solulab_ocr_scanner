import 'package:equatable/equatable.dart';

abstract class PassbookScannerEvent extends Equatable {
  const PassbookScannerEvent();

  @override
  List<Object?> get props => [];
}

class ScanPassbookFromCamera extends PassbookScannerEvent {
  const ScanPassbookFromCamera();
}

class ScanPassbookFromGallery extends PassbookScannerEvent {
  const ScanPassbookFromGallery();
}

class ResetPassbookScanner extends PassbookScannerEvent {
  const ResetPassbookScanner();
}