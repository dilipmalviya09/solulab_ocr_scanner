import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';

import '../../features/card_scanner/data/datasources/card_ocr_datasource.dart';
import '../../features/card_scanner/data/repositories/card_repository_impl.dart';
import '../../features/card_scanner/domain/repositories/card_repository.dart';
import '../../features/card_scanner/domain/usecases/scan_card_usecase.dart';
import '../../features/card_scanner/presentation/bloc/card_scanner_bloc.dart';

import '../../features/passbook_scanner/data/datasources/passbook_ocr_datasource.dart';
import '../../features/passbook_scanner/data/repositories/passbook_repository_impl.dart';
import '../../features/passbook_scanner/domain/repositories/passbook_repository.dart';
import '../../features/passbook_scanner/domain/usecases/scan_passbook_usecase.dart';
import '../../features/passbook_scanner/presentation/bloc/passbook_scanner_bloc.dart';

import '../../shared/parsers/card_parser.dart';
import '../../shared/parsers/passbook_parser.dart';
import '../../shared/services/ocr_service.dart';

/// Global service locator instance.
final GetIt sl = GetIt.instance;

/// Registers all dependencies.
///
/// Call once from [main] before [runApp].
Future<void> initDependencies() async {
  // ── External / Infrastructure ────────────────────────────────────────────

  sl.registerLazySingleton<ImagePicker>(() => ImagePicker());

  // ── Shared Services ───────────────────────────────────────────────────────

  sl.registerLazySingleton<OcrService>(() => OcrService());

  // ── Shared Parsers ────────────────────────────────────────────────────────
  // Registered as singletons — parsers are stateless and safe to share.

  sl.registerLazySingleton<CardParser>(() => const CardParser());
  sl.registerLazySingleton<PassbookParser>(() => const PassbookParser());

  // ── Card Scanner ──────────────────────────────────────────────────────────

  sl.registerLazySingleton<CardOcrDataSource>(
    () => CardOcrDataSourceImpl(
      ocrService: sl(),
      cardParser: sl(),
    ),
  );

  sl.registerLazySingleton<CardRepository>(
    () => CardRepositoryImpl(dataSource: sl()),
  );

  sl.registerLazySingleton<ScanCardUsecase>(
    () => ScanCardUsecase(sl()),
  );

  // BLoC is registered as a factory so each page gets a fresh instance.
  sl.registerFactory<CardScannerBloc>(
    () => CardScannerBloc(
      scanCardUsecase: sl(),
      imagePicker: sl(),
    ),
  );

  // ── Passbook Scanner ──────────────────────────────────────────────────────

  sl.registerLazySingleton<PassbookOcrDataSource>(
    () => PassbookOcrDataSourceImpl(
      ocrService: sl(),
      passbookParser: sl(),
    ),
  );

  sl.registerLazySingleton<PassbookRepository>(
    () => PassbookRepositoryImpl(dataSource: sl()),
  );

  sl.registerLazySingleton<ScanPassbookUsecase>(
    () => ScanPassbookUsecase(sl()),
  );

  sl.registerFactory<PassbookScannerBloc>(
    () => PassbookScannerBloc(
      scanPassbookUsecase: sl(),
      imagePicker: sl(),
    ),
  );
}