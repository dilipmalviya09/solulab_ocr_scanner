import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:solulab_scanner/core/error/failures.dart';
import 'package:solulab_scanner/features/card_scanner/domain/entities/card_details.dart';
import 'package:solulab_scanner/features/card_scanner/domain/usecases/scan_card_usecase.dart';
import 'package:solulab_scanner/features/card_scanner/presentation/bloc/card_scanner_bloc.dart';
import 'package:solulab_scanner/features/card_scanner/presentation/bloc/card_scanner_event.dart';
import 'package:solulab_scanner/features/card_scanner/presentation/bloc/card_scanner_state.dart';

@GenerateMocks([ScanCardUsecase, ImagePicker])
import 'card_scanner_bloc_test.mocks.dart';

void main() {
  late MockScanCardUsecase mockUsecase;
  late MockImagePicker mockImagePicker;

  setUp(() {
    mockUsecase = MockScanCardUsecase();
    mockImagePicker = MockImagePicker();
  });

  CardScannerBloc buildBloc() => CardScannerBloc(
        scanCardUsecase: mockUsecase,
        imagePicker: mockImagePicker,
      );

  const tImagePath = '/tmp/test_card.jpg';
  var tXFile = XFile(tImagePath);
  const tCardDetails = CardDetails(
    cardNumber: '4111111111111111',
    expiryDate: '12/26',
    cardHolderName: 'JOHN DOE',
    cardType: CardType.visa,
    isValid: true,
  );

  group('CardScannerBloc', () {
    test('initial state is CardScannerInitial', () {
      expect(buildBloc().state, isA<CardScannerInitial>());
    });

    // ── ScanCardFromGallery ────────────────────────────────────────────────

    blocTest<CardScannerBloc, CardScannerState>(
      'emits [Loading, Success] when gallery scan succeeds',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
          preferredCameraDevice: anyNamed('preferredCameraDevice'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async => const Right(tCardDetails),
        );
      },
      act: (bloc) => bloc.add(const ScanCardFromGallery()),
      expect: () => [
        isA<CardScannerLoading>(),
        isA<CardScannerSuccess>(),
      ],
      verify: (_) {
        verify(mockUsecase(
          const ScanCardParams(imagePath: tImagePath),
        )).called(1);
      },
    );

    blocTest<CardScannerBloc, CardScannerState>(
      'emits [Loading, Error] when use case returns OcrFailure',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
          preferredCameraDevice: anyNamed('preferredCameraDevice'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async =>
              const Left(OcrFailure(message: 'Could not read text.')),
        );
      },
      act: (bloc) => bloc.add(const ScanCardFromGallery()),
      expect: () => [
        isA<CardScannerLoading>(),
        isA<CardScannerError>(),
      ],
    );

    blocTest<CardScannerBloc, CardScannerState>(
      'emits [Loading, NoDataFound] when card has no data',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
          preferredCameraDevice: anyNamed('preferredCameraDevice'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async => const Right(CardDetails()), // empty details
        );
      },
      act: (bloc) => bloc.add(const ScanCardFromGallery()),
      expect: () => [
        isA<CardScannerLoading>(),
        isA<CardScannerNoDataFound>(),
      ],
    );

    blocTest<CardScannerBloc, CardScannerState>(
      'emits nothing when user cancels image picker',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
          preferredCameraDevice: anyNamed('preferredCameraDevice'),
        )).thenAnswer((_) async => null); // cancelled
      },
      act: (bloc) => bloc.add(const ScanCardFromGallery()),
      expect: () => const [],
    );

    // ── ResetCardScanner ───────────────────────────────────────────────────

    blocTest<CardScannerBloc, CardScannerState>(
      'returns to Initial state on ResetCardScanner',
      build: buildBloc,
      seed: () => const CardScannerSuccess(
        cardDetails: tCardDetails,
        imagePath: tImagePath,
      ),
      act: (bloc) => bloc.add(const ResetCardScanner()),
      expect: () => [isA<CardScannerInitial>()],
    );

    // ── Success state properties ───────────────────────────────────────────

    blocTest<CardScannerBloc, CardScannerState>(
      'success state carries correct card details and image path',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
          preferredCameraDevice: anyNamed('preferredCameraDevice'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async => const Right(tCardDetails),
        );
      },
      act: (bloc) => bloc.add(const ScanCardFromGallery()),
      verify: (bloc) {
        final state = bloc.state as CardScannerSuccess;
        expect(state.cardDetails.cardNumber, '4111111111111111');
        expect(state.cardDetails.cardType, CardType.visa);
        expect(state.cardDetails.isValid, isTrue);
        expect(state.imagePath, tImagePath);
      },
    );
  });
}