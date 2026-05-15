import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/bank_details.dart';
import '../../domain/repositories/passbook_repository.dart';
import '../datasources/passbook_ocr_datasource.dart';

class PassbookRepositoryImpl implements PassbookRepository {
  const PassbookRepositoryImpl({required PassbookOcrDataSource dataSource})
      : _dataSource = dataSource;

  final PassbookOcrDataSource _dataSource;

  @override
  Future<Either<Failure, BankDetails>> scanPassbook(String imagePath) async {
    try {
      final model = await _dataSource.extractBankDetails(imagePath);
      return Right(model);
    } on OcrException catch (e) {
      return Left(OcrFailure(message: e.message));
    } on ParseException catch (e) {
      return Left(ParseFailure(message: e.message));
    } on ImagePickerException catch (e) {
      return Left(ImagePickerFailure(message: e.message));
    } catch (e) {
      return Left(OcrFailure(message: 'Unexpected error: ${e.toString()}'));
    }
  }
}