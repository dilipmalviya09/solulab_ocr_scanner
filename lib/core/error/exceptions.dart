class OcrException implements Exception {
  final String message;
  const OcrException({required this.message});
  @override
  String toString() => 'OcrException: $message';
}

class ParseException implements Exception {
  final String message;
  const ParseException({required this.message});
  @override
  String toString() => 'ParseException: $message';
}

class ImagePickerException implements Exception {
  final String message;
  const ImagePickerException({required this.message});
  @override
  String toString() => 'ImagePickerException: $message';
}

class PermissionException implements Exception {
  final String message;
  const PermissionException({required this.message});
  @override
  String toString() => 'PermissionException: $message';
}