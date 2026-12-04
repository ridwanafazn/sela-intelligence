import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('drawables named from Dart survive release shrinking', () {
    final dart = File('lib/core/notifications/notification_service_native.dart')
        .readAsStringSync();
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    final names = RegExp(r'@drawable/\w+')
        .allMatches(dart)
        .map((match) => match[0]!)
        .toSet();

    expect(names, isNotEmpty);
    for (final name in names) {
      expect(keep, contains(name));
    }
  });
}
