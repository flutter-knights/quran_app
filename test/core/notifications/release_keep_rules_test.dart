import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release shrinking keeps the icons Android looks up by name', () {
    final keep = File(
      'android/app/src/main/res/raw/keep.xml',
    ).readAsStringSync();
    for (final resource in [
      '@raw/*',
      '@drawable/audio_service_*',
      '@drawable/ic_stat_alfurqan',
    ]) {
      expect(keep, contains(resource));
    }
  });
}
