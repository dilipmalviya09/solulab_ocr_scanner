import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  const Failure({required this.message});

  @override
  List<Object> get props => [message];
}

class OcrFailure extends Failure {
  const OcrFailure({required super.message});
}

class ParseFailure extends Failure {
  const ParseFailure({required super.message});
}

class PermissionFailure extends Failure {
  const PermissionFailure({required super.message});
}

class ImagePickerFailure extends Failure {
  const ImagePickerFailure({required super.message});
}

class NoDataFoundFailure extends Failure {
  const NoDataFoundFailure({required super.message});
}