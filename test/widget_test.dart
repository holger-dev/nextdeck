import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nextdeck/version.dart';

void main() {
  test('Version in der App und in pubspec.yaml stimmen überein', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();
    final line = pubspec.firstWhere((l) => l.startsWith('version:'));
    expect(kAppVersion, line.substring('version:'.length).trim());
  });
}
