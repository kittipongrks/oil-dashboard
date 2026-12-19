import 'dart:io';

/// Reads a fixture file from `test/fixtures`.
String readFixture(String name) {
  return File('test/fixtures/$name').readAsStringSync();
}
