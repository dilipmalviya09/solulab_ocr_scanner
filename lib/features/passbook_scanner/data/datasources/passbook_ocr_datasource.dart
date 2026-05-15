import '../../../../core/error/exceptions.dart';
import '../../../../shared/parsers/passbook_parser.dart';
import '../../../../shared/services/ocr_service.dart';
import '../models/bank_details_model.dart';

abstract class PassbookOcrDataSource {
  Future<BankDetailsModel> extractBankDetails(String imagePath);
}

class PassbookOcrDataSourceImpl implements PassbookOcrDataSource {
  const PassbookOcrDataSourceImpl({
    required OcrService ocrService,
    required PassbookParser passbookParser,
  })  : _ocrService = ocrService,
        _passbookParser = passbookParser;

  final OcrService _ocrService;
  final PassbookParser _passbookParser;

  @override
  Future<BankDetailsModel> extractBankDetails(String imagePath) async {
    final rawText = await _ocrService.recognizeText(imagePath);

    final details = _passbookParser.parsePassbook(rawText);

    if (!details.hasAnyData) {
      throw const ParseException(
        message: 'No bank details could be extracted from this image.',
      );
    }

    return BankDetailsModel.fromEntity(details);
  }
}