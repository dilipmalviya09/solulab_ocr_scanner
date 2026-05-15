import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../domain/usecases/scan_passbook_usecase.dart';
import 'passbook_scanner_event.dart';
import 'passbook_scanner_state.dart';

class PassbookScannerBloc
    extends Bloc<PassbookScannerEvent, PassbookScannerState> {
  PassbookScannerBloc({
    required ScanPassbookUsecase scanPassbookUsecase,
    required ImagePicker imagePicker,
  })  : _scanPassbookUsecase = scanPassbookUsecase,
        _imagePicker = imagePicker,
        super(const PassbookScannerInitial()) {
    on<ScanPassbookFromCamera>(_onScanFromCamera);
    on<ScanPassbookFromGallery>(_onScanFromGallery);
    on<ResetPassbookScanner>(_onReset);
  }

  final ScanPassbookUsecase _scanPassbookUsecase;
  final ImagePicker _imagePicker;

  Future<void> _onScanFromCamera(
    ScanPassbookFromCamera event,
    Emitter<PassbookScannerState> emit,
  ) async {
    await _pickAndProcess(emit, ImageSource.camera);
  }

  Future<void> _onScanFromGallery(
    ScanPassbookFromGallery event,
    Emitter<PassbookScannerState> emit,
  ) async {
    await _pickAndProcess(emit, ImageSource.gallery);
  }

  Future<void> _pickAndProcess(
    Emitter<PassbookScannerState> emit,
    ImageSource source,
  ) async {
    final XFile? file = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
    );

    if (file == null) return;

    emit(const PassbookScannerLoading());

    final result = await _scanPassbookUsecase(
      ScanPassbookParams(imagePath: file.path),
    );

    result.fold(
      (failure) => emit(PassbookScannerError(message: failure.message)),
      (bankDetails) {
        if (!bankDetails.hasAnyData) {
          emit(PassbookScannerNoDataFound(imagePath: file.path));
        } else {
          emit(PassbookScannerSuccess(
            bankDetails: bankDetails,
            imagePath: file.path,
          ));
        }
      },
    );
  }

  void _onReset(
    ResetPassbookScanner event,
    Emitter<PassbookScannerState> emit,
  ) {
    emit(const PassbookScannerInitial());
  }
}