import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/surah/data/datasources/mushaf_local_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(rootBundle.clear);
  tearDown(() => messenger.setMockMessageHandler('flutter/assets', null));

  test('a page that could not be read once can be read again', () async {
    var reads = 0;
    messenger.setMockMessageHandler('flutter/assets', (_) async {
      reads++;
      if (reads == 1) return null;
      return File(
        'assets/mushaf/bounds/page_294.json',
      ).readAsBytesSync().buffer.asByteData();
    });
    final source = MushafLocalDataSource();
    await expectLater(source.getPage(294), throwsA(anything));
    expect((await source.getPage(294)).ayahs, isNotEmpty);
    await source.getPage(294);
    expect(reads, 2);
  });
}
