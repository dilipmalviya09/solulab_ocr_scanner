import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../domain/usecases/scan_card_usecase.dart';
import 'card_scanner_event.dart';
import 'card_scanner_state.dart';

class CardScannerBloc extends Bloc<CardScannerEvent, CardScannerState> {
  CardScannerBloc({
    required ScanCardUsecase scanCardUsecase,
    required ImagePicker imagePicker,
  })  : _scanCardUsecase = scanCardUsecase,
        _imagePicker = imagePicker,
        super(const CardScannerInitial()) {
    on<ScanCardFromCamera>(_onScanFromCamera);
    on<ScanCardFromGallery>(_onScanFromGallery);
    on<ResetCardScanner>(_onReset);
  }

  final ScanCardUsecase _scanCardUsecase;
  final ImagePicker _imagePicker;

  Future<void> _onScanFromCamera(
    ScanCardFromCamera event,
    Emitter<CardScannerState> emit,
  ) async {
    await _pickAndProcess(emit, ImageSource.camera);
  }

  Future<void> _onScanFromGallery(
    ScanCardFromGallery event,
    Emitter<CardScannerState> emit,
  ) async {
    await _pickAndProcess(emit, ImageSource.gallery);
  }

  Future<void> _pickAndProcess(
    Emitter<CardScannerState> emit,
    ImageSource source,
  ) async {
    final XFile? file = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
      preferredCameraDevice: CameraDevice.rear,
    );

    if (file == null) return; // User cancelled — stay in current state.

    emit(const CardScannerLoading());

    final result = await _scanCardUsecase(
      ScanCardParams(imagePath: file.path),
    );

    result.fold(
      (failure) => emit(CardScannerError(message: failure.message)),
      (cardDetails) {
        if (!cardDetails.hasAnyData) {
          emit(CardScannerNoDataFound(imagePath: file.path));
        } else {
          emit(CardScannerSuccess(
            cardDetails: cardDetails,
            imagePath: file.path,
          ));
        }
      },
    );
  }

  void _onReset(ResetCardScanner event, Emitter<CardScannerState> emit) {
    emit(const CardScannerInitial());
  }
}