import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../core/error/exceptions.dart';

/// Wraps Google ML Kit Text Recognition.
///
/// Responsibilities:
///   - Accept an image file path.
///   - Return the raw recognised text as a single String.
///   - Translate ML Kit errors into [OcrException].
///
/// The caller owns the image lifecycle; this service does not delete files.
class OcrService {
  OcrService() : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  /// Runs OCR on the image at [imagePath] and returns the full recognised text.
  ///
  /// Throws [OcrException] on failure.
  Future<String> recognizeText(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText result = await _recognizer.processImage(inputImage);

      if (result.text.trim().isEmpty) {
        throw const OcrException(
          message: 'No text could be recognised in the image.',
        );
      }

      return result.text;
    } on OcrException {
      rethrow;
    } catch (e) {
      throw OcrException(message: 'OCR processing failed: ${e.toString()}');
    }
  }

  /// Call when the app is being disposed to release ML Kit resources.
  Future<void> dispose() async {
    await _recognizer.close();
  }
}