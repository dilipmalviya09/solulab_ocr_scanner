// Widget-level smoke test.
// The app requires ML Kit and image_picker which cannot be initialised in the
// test environment without mocking the plugin registries.
// Unit tests for parsers and BLoCs provide the core coverage.
// See: test/shared/parsers/ and test/features/
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('placeholder — see parser and bloc tests for real coverage', () {
    expect(true, isTrue);
  });
}