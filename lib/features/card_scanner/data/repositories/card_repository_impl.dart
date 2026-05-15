import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/card_details.dart';
import '../../domain/repositories/card_repository.dart';
import '../datasources/card_ocr_datasource.dart';

class CardRepositoryImpl implements CardRepository {
  const CardRepositoryImpl({required CardOcrDataSource dataSource})
      : _dataSource = dataSource;

  final CardOcrDataSource _dataSource;

  @override
  Future<Either<Failure, CardDetails>> scanCard(String imagePath) async {
    try {
      final model = await _dataSource.extractCardDetails(imagePath);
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