import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/bank_details.dart';

abstract class PassbookRepository {
  /// Runs OCR on the image at [imagePath] and returns parsed [BankDetails].
  Future<Either<Failure, BankDetails>> scanPassbook(String imagePath);
}