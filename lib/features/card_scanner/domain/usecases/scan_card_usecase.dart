import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/card_details.dart';
import '../repositories/card_repository.dart';

class ScanCardUsecase implements UseCase<CardDetails, ScanCardParams> {
  const ScanCardUsecase(this._repository);

  final CardRepository _repository;

  @override
  Future<Either<Failure, CardDetails>> call(ScanCardParams params) {
    return _repository.scanCard(params.imagePath);
  }
}

class ScanCardParams extends Equatable {
  const ScanCardParams({required this.imagePath});

  final String imagePath;

  @override
  List<Object> get props => [imagePath];
}