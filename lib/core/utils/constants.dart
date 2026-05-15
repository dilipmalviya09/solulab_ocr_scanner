class AppConstants {
  AppConstants._();

  // Card number constraints
  static const int minCardLength = 13;
  static const int maxCardLength = 19;

  // Account number constraints (Indian banks: 9–18 digits)
  static const int minAccountLength = 9;
  static const int maxAccountLength = 18;

  // IFSC: 4 letters + '0' + 6 alphanumeric = 11 chars
  static const int ifscLength = 11;

  // UI strings
  static const String appName = 'SoluLab Scanner';
  static const String cardScannerTitle = 'Card Scanner';
  static const String passbookScannerTitle = 'Passbook Scanner';

  static const String scanWithCamera = 'Scan with Camera';
  static const String uploadFromGallery = 'Upload from Gallery';
  static const String rescan = 'Scan Again';

  static const String cardNumber = 'Card Number';
  static const String expiryDate = 'Expiry Date';
  static const String cardHolder = 'Card Holder';
  static const String cardType = 'Card Type';

  static const String accountHolder = 'Account Holder';
  static const String accountNumber = 'Account Number';
  static const String ifscCode = 'IFSC Code';

  static const String errorNoImageSelected = 'No image selected.';
  static const String errorOcrFailed = 'Could not read text from the image. Please try a clearer image.';
  static const String errorNoCardData = 'No valid card data found. Please ensure the card is fully visible and well-lit.';
  static const String errorNoBankData = 'No bank details found. Please ensure the document is fully visible and well-lit.';
  static const String errorInvalidCard = 'The card number detected is invalid. Please rescan.';
}