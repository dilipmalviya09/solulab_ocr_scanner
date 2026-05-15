import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/bank_details.dart';
import '../repositories/passbook_repository.dart';

class ScanPassbookUsecase implements UseCase<BankDetails, ScanPassbookParams> {
  const ScanPassbookUsecase(this._repository);

  final PassbookRepository _repository;

  @override
  Future<Either<Failure, BankDetails>> call(ScanPassbookParams params) {
    return _repository.scanPassbook(params.imagePath);
  }
}

class ScanPassbookParams extends Equatable {
  const ScanPassbookParams({required this.imagePath});

  final String imagePath;

  @override
  List<Object> get props => [imagePath];
}