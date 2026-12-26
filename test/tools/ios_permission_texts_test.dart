import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every permission question of the iPhone is also in Arabic', () {
    final asked = RegExp(r'<key>(NS\w+UsageDescription)</key>')
        .allMatches(File('ios/Runner/Info.plist').readAsStringSync())
        .map((match) => match[1]);
    final arabic = File(
      'ios/Runner/ar.lproj/InfoPlist.strings',
    ).readAsStringSync();
    expect(asked, isNotEmpty);
    expect(asked.where((key) => !arabic.contains('"$key" = ')), isEmpty);
  });
}
