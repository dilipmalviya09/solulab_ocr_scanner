import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/card_details.dart';

abstract class CardRepository {
  /// Runs OCR on the image at [imagePath] and returns parsed [CardDetails].
  Future<Either<Failure, CardDetails>> scanCard(String imagePath);
}