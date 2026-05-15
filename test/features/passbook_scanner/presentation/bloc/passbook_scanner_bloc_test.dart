import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:solulab_scanner/core/error/failures.dart';
import 'package:solulab_scanner/features/passbook_scanner/domain/entities/bank_details.dart';
import 'package:solulab_scanner/features/passbook_scanner/domain/usecases/scan_passbook_usecase.dart';
import 'package:solulab_scanner/features/passbook_scanner/presentation/bloc/passbook_scanner_bloc.dart';
import 'package:solulab_scanner/features/passbook_scanner/presentation/bloc/passbook_scanner_event.dart';
import 'package:solulab_scanner/features/passbook_scanner/presentation/bloc/passbook_scanner_state.dart';

@GenerateMocks([ScanPassbookUsecase, ImagePicker])
import 'passbook_scanner_bloc_test.mocks.dart';

void main() {
  late MockScanPassbookUsecase mockUsecase;
  late MockImagePicker mockImagePicker;

  setUp(() {
    mockUsecase = MockScanPassbookUsecase();
    mockImagePicker = MockImagePicker();
  });

  PassbookScannerBloc buildBloc() => PassbookScannerBloc(
        scanPassbookUsecase: mockUsecase,
        imagePicker: mockImagePicker,
      );

  const tImagePath = '/tmp/test_passbook.jpg';
  var tXFile = XFile(tImagePath);
  const tBankDetails = BankDetails(
    accountHolderName: 'RAHUL KUMAR',
    accountNumber: '32145678901234',
    ifscCode: 'SBIN0001234',
    bankName: 'State Bank of India',
  );

  group('PassbookScannerBloc', () {
    test('initial state is PassbookScannerInitial', () {
      expect(buildBloc().state, isA<PassbookScannerInitial>());
    });

    // ── ScanPassbookFromGallery ────────────────────────────────────────────

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, Success] when gallery scan succeeds',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async => const Right(tBankDetails),
        );
      },
      act: (bloc) => bloc.add(const ScanPassbookFromGallery()),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerSuccess>(),
      ],
    );

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, Error] when use case returns ParseFailure',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async =>
              const Left(ParseFailure(message: 'No bank details found.')),
        );
      },
      act: (bloc) => bloc.add(const ScanPassbookFromGallery()),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerError>(),
      ],
    );

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, NoDataFound] when bank details are empty',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async => const Right(BankDetails()), // empty
        );
      },
      act: (bloc) => bloc.add(const ScanPassbookFromGallery()),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerNoDataFound>(),
      ],
    );

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits nothing when user cancels picker',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
        )).thenAnswer((_) async => null);
      },
      act: (bloc) => bloc.add(const ScanPassbookFromGallery()),
      expect: () => const [],
    );

    // ── ScanPassbookFromCamera ─────────────────────────────────────────────

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, Success] when camera scan succeeds',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async => const Right(tBankDetails),
        );
      },
      act: (bloc) => bloc.add(const ScanPassbookFromCamera()),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerSuccess>(),
      ],
    );

    // ── ResetPassbookScanner ───────────────────────────────────────────────

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'returns to Initial state on ResetPassbookScanner',
      build: buildBloc,
      seed: () => const PassbookScannerSuccess(
        bankDetails: tBankDetails,
        imagePath: tImagePath,
      ),
      act: (bloc) => bloc.add(const ResetPassbookScanner()),
      expect: () => [isA<PassbookScannerInitial>()],
    );

    // ── Success state properties ───────────────────────────────────────────

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'success state carries correct bank details and image path',
      build: buildBloc,
      setUp: () {
        when(mockImagePicker.pickImage(
          source: anyNamed('source'),
          imageQuality: anyNamed('imageQuality'),
        )).thenAnswer((_) async => tXFile);
        when(mockUsecase(any)).thenAnswer(
          (_) async => const Right(tBankDetails),
        );
      },
      act: (bloc) => bloc.add(const ScanPassbookFromGallery()),
      verify: (bloc) {
        final state = bloc.state as PassbookScannerSuccess;
        expect(state.bankDetails.accountNumber, '32145678901234');
        expect(state.bankDetails.ifscCode, 'SBIN0001234');
        expect(state.bankDetails.bankName, 'State Bank of India');
        expect(state.imagePath, tImagePath);
      },
    );
  });
}