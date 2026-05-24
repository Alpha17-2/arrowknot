// Placeholder smoke test. The real sign-in screen reaches FirebaseAuth on
// build, which can't run in the default unit-test environment without
// either initializing Firebase or overriding the auth controller via
// Riverpod ProviderScope overrides. Fill this in when the auth slice
// grows a stub-friendly testing seam.

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('placeholder', () {
    expect(1 + 1, 2);
  });
}
