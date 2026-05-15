# SoluLab Scanner

A production-quality Flutter application that uses Google ML Kit OCR to scan credit/debit cards and bank passbooks, extracting structured financial data entirely on-device.

---

## Table of Contents

1. [Setup & Running](#setup--running)
2. [Architecture](#architecture)
3. [Libraries Used](#libraries-used)
4. [Core Algorithms](#core-algorithms)
5. [Parsing Logic Design](#parsing-logic-design)
6. [Testing](#testing)
7. [Assumptions](#assumptions)
8. [Skipped Features & Why](#skipped-features--why)
9. [Interview Discussion Points](#interview-discussion-points)

---

## Setup & Running

### Prerequisites

| Tool | Version |
|------|---------|
| Flutter | ≥ 3.19 |
| Dart | ≥ 3.2 |
| Android SDK | API 21+ |
| Xcode (iOS) | ≥ 15 |

### Steps

```bash
# 1. Clone / navigate to the project
cd solulab_scanner

# 2. Install dependencies
flutter pub get

# 3. Run on a connected device / emulator
flutter run

# 4. Run unit tests
flutter test

# 5. Generate mock files required by BLoC tests (one-time)
dart run build_runner build --delete-conflicting-outputs
```

> **Note for iOS:** Run `pod install` inside `ios/` after `flutter pub get`.

### Android Permissions

The following are already declared in `AndroidManifest.xml`:
- `CAMERA` — for live camera capture
- `READ_EXTERNAL_STORAGE` / `READ_MEDIA_IMAGES` — for gallery access

### iOS Permissions

The following are already declared in `Info.plist`:
- `NSCameraUsageDescription`
- `NSPhotoLibraryUsageDescription`

---

## Architecture

The project uses **Clean Architecture** with a **Feature-First** folder layout.

```
lib/
├── core/
│   ├── di/                    # Dependency injection (get_it)
│   ├── error/                 # Failures & exceptions
│   ├── theme/                 # App theme
│   ├── usecases/              # Base UseCase contract
│   └── utils/                 # Constants
│
├── shared/
│   ├── parsers/
│   │   ├── luhn_validator.dart    ← manual Luhn algorithm
│   │   ├── card_parser.dart       ← manual card parser
│   │   └── passbook_parser.dart   ← manual passbook parser
│   ├── services/
│   │   └── ocr_service.dart       ← ML Kit wrapper
│   └── widgets/               # Reusable UI components
│
└── features/
    ├── home/
    │   └── presentation/
    │       └── pages/home_page.dart
    │
    ├── card_scanner/
    │   ├── data/
    │   │   ├── datasources/   # CardOcrDataSource
    │   │   ├── models/        # CardDetailsModel (extends entity)
    │   │   └── repositories/  # CardRepositoryImpl
    │   ├── domain/
    │   │   ├── entities/      # CardDetails, CardType
    │   │   ├── repositories/  # CardRepository (abstract)
    │   │   └── usecases/      # ScanCardUsecase
    │   └── presentation/
    │       ├── bloc/          # CardScannerBloc / Event / State
    │       ├── pages/         # CardScannerPage
    │       └── widgets/       # CardDisplayWidget
    │
    └── passbook_scanner/
        ├── data/
        ├── domain/
        └── presentation/      # (same structure as card_scanner)
```

### Layer Responsibilities

| Layer | Responsibility |
|-------|---------------|
| **Domain** | Pure Dart entities, repository interfaces, use-case contracts. No framework dependencies. |
| **Data** | Implements repository interfaces. Calls OCR service, invokes parsers, maps to/from models. |
| **Presentation** | BLoC manages state. Pages react to state. No business logic in UI. |
| **Shared** | Cross-feature utilities: OCR service, parsers, reusable widgets. |

---

## Libraries Used

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_bloc` | ^8.1.6 | State management |
| `bloc` | ^8.1.4 | Core BLoC library |
| `equatable` | ^2.0.5 | Value equality for states/entities |
| `get_it` | ^7.7.0 | Dependency injection service locator |
| `google_mlkit_text_recognition` | ^0.13.0 | On-device OCR via ML Kit |
| `image_picker` | ^1.1.2 | Camera capture & gallery selection |
| `dartz` | ^0.10.1 | `Either<Failure, T>` for functional error handling |
| `bloc_test` | ^9.1.7 | BLoC-specific test utilities |
| `mockito` | ^5.4.4 | Mocking for unit tests |

---

## Core Algorithms

### 1. Luhn Algorithm (`lib/shared/parsers/luhn_validator.dart`)

```dart
static bool isValidCard(String cardNumber) {
  final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 13 || digits.length > 19) return false;

  int sum = 0;
  bool shouldDouble = false;

  for (int i = digits.length - 1; i >= 0; i--) {
    int digit = int.parse(digits[i]);
    if (shouldDouble) {
      digit *= 2;
      if (digit > 9) digit -= 9;
    }
    sum += digit;
    shouldDouble = !shouldDouble;
  }

  return sum % 10 == 0;
}
```

**Steps:**
1. Strip non-digits.
2. Iterate right-to-left; double every second digit.
3. If the doubled value > 9, subtract 9 (equivalent to summing its digits).
4. Valid when total % 10 == 0.

---

### 2. Card Parser (`lib/shared/parsers/card_parser.dart`)

**Function signature:** `CardDetails parseCard(String rawText)`

#### Card Number Extraction Strategy

| Priority | Pattern | Example |
|----------|---------|---------|
| 1 | 4-4-4-4 grouped (space/dash/dot) | `4111 1111 1111 1111` |
| 2 | 16 continuous digits | `4111111111111111` |
| 3 | Amex 4-6-5 | `3782 822463 10005` |
| 4 | Any 13-19 digit Luhn-valid run | Fallback |

All candidates are validated with the Luhn algorithm before being accepted.

#### OCR Noise Correction

Performed *only in digit-extraction context* to avoid corrupting the cardholder name:

| OCR glyph | Corrected to | Reason |
|-----------|-------------|--------|
| `O` / `o` | `0` | Most common OCR confusion |
| `I` / `l` | `1` | Vertical bar confusion |
| `S` | `5` | Serif font confusion |
| `B` | `8` | Shape similarity |
| `G` | `6` | Shape similarity |
| `Z` | `2` | Shape similarity |

Context detection: a character is normalised only when its left or right neighbour is already a confirmed digit.

#### Expiry Date Formats Handled

- `MM/YY`, `MM/YYYY` (most common)
- `MM-YY`, `MM.YY`
- `MMYY` as 4-digit run
- Contextual: near labels `VALID THRU`, `EXPIRY`, `EXP`, `GOOD THRU`

Invalid months (>12) and past years (>5 years ago) are rejected.

#### Cardholder Name Extraction

1. Check for `NAME:` / `CARD HOLDER:` label prefix.
2. Heuristic: find a line containing ≥ 2 words composed only of letters/spaces/dots.
3. Exclude lines matching known card-network keywords (`VISA`, `MASTERCARD`, etc.).

---

### 3. Passbook Parser (`lib/shared/parsers/passbook_parser.dart`)

**Function signature:** `BankDetails parsePassbook(String rawText)`

#### IFSC Code — Regex Pattern

```
[A-Z]{4}0[A-Z0-9]{6}
```
- 4 uppercase alpha characters (bank code)
- Literal `0` (mandated by RBI)
- 6 uppercase alphanumeric characters (branch code)
- Total: 11 characters

#### Account Number Disambiguation

Multiple 9–18 digit runs may appear in a passbook. The parser applies these filters to discard false positives:

| Filter | Rationale |
|--------|-----------|
| 10-digit starting 6-9 | Indian mobile numbers |
| 6-digit exactly | Postal PIN codes |
| All same digit | Clearly not an account number |
| Labelled A/C No. | Highest-confidence; extracted first |

Remaining candidates are sorted by length (longer = more likely account number for Indian banks).

#### Name Extraction

1. **Labelled:** Line matching `Name:`, `Account Holder:`, `Customer Name:` etc.
2. **Caps heuristic:** All-uppercase line, ≥2 words, no digits, not a known banking keyword.

---

## Testing

Run all tests:
```bash
flutter test
```

Generate mocks (required before running BLoC tests):
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Test Coverage

| Test File | What It Tests |
|-----------|--------------|
| `test/shared/parsers/luhn_validator_test.dart` | Luhn algorithm: valid cards, invalid cards, edge cases |
| `test/shared/parsers/card_parser_test.dart` | Card number extraction, expiry parsing, name extraction, card type, masking |
| `test/shared/parsers/passbook_parser_test.dart` | IFSC extraction, account number disambiguation, name extraction, bank name detection |
| `test/features/card_scanner/.../card_scanner_bloc_test.dart` | CardScannerBloc state transitions |
| `test/features/passbook_scanner/.../passbook_scanner_bloc_test.dart` | PassbookScannerBloc state transitions |

---

## Assumptions

1. **Indian banking context:** Account number length (9–18 digits) and IFSC format follow RBI standards. Phone number filtering targets Indian numbers (10 digits, starts 6–9).

2. **Latin script only:** ML Kit is configured for `TextRecognitionScript.latin`. Documents in Devanagari or other scripts will not be OCR'd correctly.

3. **Card number = Luhn valid:** Any digit sequence that passes Luhn is treated as a card number. A very small number of real card numbers may fail Luhn due to OCR errors that still produce a valid Luhn checksum — this is an inherent limitation of off-device OCR.

4. **No backend / cloud calls:** All processing — OCR, parsing, validation — happens on-device.

5. **Image quality:** The parser handles common OCR noise but requires that the image be reasonably well-lit and in focus. Severely blurred images will fail OCR entirely.

6. **Cardholder name is optional:** Many card designs emboss the name in the same font as card numbers, making extraction unreliable. The app handles its absence gracefully.

---

## Skipped Features & Why

| Feature | Status | Reason |
|---------|--------|--------|
| **Live camera overlay** (real-time bounding boxes) | Skipped | Requires the `camera` package and continuous ML Kit inference. Adds significant complexity and battery drain for marginal UX gain in an assignment context. `image_picker` captures a high-quality still frame which produces better OCR. |
| **NFC card reading** | Skipped | Outside scope; requires physical NFC hardware, OS-level entitlements, and card-specific APDU commands. |
| **Card network logo assets** | Skipped | Asset files are not included. Card type is shown as text (`VISA`, `MC`, etc.). |
| **Persistence / history** | Skipped | Not required by the assignment. Would need SQLite or Hive. |
| **Multi-language passbooks** | Skipped | Non-Latin scripts require additional ML Kit language models and transliteration logic. |
| **Image cropping / pre-processing** | Skipped | Would improve OCR accuracy on skewed scans. Could be added using `image` package without dependencies on parsing libraries. |

---

## Interview Discussion Points

### Handling noisy OCR data

- **Context-sensitive substitution:** O→0 and I→1 substitutions are applied only when a character is adjacent to a confirmed digit, preventing corruption of alphabetic fields like the cardholder name.
- **Multiple extraction strategies:** The card number extractor tries grouped formats first (higher confidence) before falling back to raw digit sequences.
- **Luhn as a filter:** Any digit sequence that doesn't pass Luhn is discarded. This eliminates most false positives from phone numbers, account numbers, etc. that appear in the OCR output.

### Parser design decisions

- **No state:** Both parsers are `const` classes with pure functions — no instance state, safe to share as singletons.
- **Priority ordering:** Each field uses the highest-confidence strategy first (labelled → heuristic → fallback) to minimise false positives.
- **Separation of OCR and parsing:** `OcrService` only returns raw text. Parsers only receive strings. This makes parsers fully unit-testable without any I/O.

### Improving accuracy in production

- **Image pre-processing:** Convert to grayscale, apply adaptive thresholding (improve contrast), deskew before passing to ML Kit.
- **Multiple passes:** Run OCR at different resolutions or orientations and pick the best result by character confidence score.
- **Training data:** Fine-tune a custom ML model on a dataset of real card/passbook images with ground-truth labels.
- **Feedback loop:** Log cases where parsing returns `null` for a field, anonymise, and use them to improve parsing heuristics.

### Scaling for real-world usage

- **Async processing queue:** Offload OCR to an isolate to keep the UI thread responsive.
- **Caching:** Cache the OCR text for a given image hash so duplicate scans skip re-processing.
- **A/B testing parsers:** Deploy parser logic updates as server-driven config (regex patterns, keyword lists) without a full app release.
- **Backend validation (optional):** For enterprise use, send the last 4 digits + expiry to a backend to cross-validate against a card database without exposing the full number.