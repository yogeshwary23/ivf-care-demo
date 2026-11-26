// Runs the pure-Dart data-layer self test (686 checks) under `flutter test`.
import 'package:flutter_test/flutter_test.dart';

import '../tool/selftest.dart' as selftest;

void main() {
  test('data layer: seed, CRUD, validation, persistence, auth & permissions', () async {
    await selftest.runSelfTest();
  });
}
