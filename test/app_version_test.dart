import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:coinest/utils/app_version.dart';

void main() {
  test('Settings version matches pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .singleWhere((l) => l.startsWith('version:'));
    expect(line.split(RegExp(r'[:+]'))[1].trim(), appVersion);
  });
}
