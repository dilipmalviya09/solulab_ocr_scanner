import '../../../../core/error/exceptions.dart';
import '../../../../shared/parsers/card_parser.dart';
import '../../../../shared/services/ocr_service.dart';
import '../models/card_details_model.dart';

abstract class CardOcrDataSource {
  Future<CardDetailsModel> extractCardDetails(String imagePath);
}

class CardOcrDataSourceImpl implements CardOcrDataSource {
  const CardOcrDataSourceImpl({
    required OcrService ocrService,
    required CardParser cardParser,
  })  : _ocrService = ocrService,
        _cardParser = cardParser;

  final OcrService _ocrService;
  final CardParser _cardParser;

  @override
  Future<CardDetailsModel> extractCardDetails(String imagePath) async {
    final rawText = await _ocrService.recognizeText(imagePath);

    final details = _cardParser.parseCard(rawText);

    if (!details.hasAnyData) {
      throw const ParseException(
        message: 'No card data could be extracted from this image.',
      );
    }

    return CardDetailsModel.fromEntity(details);
  }
}