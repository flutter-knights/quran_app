import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an entry has its text, kitab and grade', () {
    final entry = parseIndexValue({'t': 'الصلاه فرض', 'c': '5', 's': 'daeef'});
    expect(entry.text, 'الصلاه فرض');
    expect(entry.chapterId, 5);
    expect(entry.status, HadithStatus.daeef);
    expect(parseIndexValue({'t': 'نص', 'c': 5}).chapterId, 5);
  });

  test('an entry keeps what is missing or odd as unknown', () {
    for (final value in [
      'نص',
      {'t': 'نص'},
      {'t': 'نص', 'c': 'odd', 's': 'mawdu'},
    ]) {
      final entry = parseIndexValue(value);
      expect(entry.text, 'نص');
      expect(entry.chapterId, isNull);
      expect(entry.status, isNull);
    }
  });

  test('a bundled book is read in its own order', () {
    final index = decodeArabicIndex(
      File('assets/json/ahadith/sahih-bukhari.json.xz').readAsBytesSync(),
    );
    expect(index, hasLength(7276));
    expect(index.keys.take(3), ['1', '2', '3']);
    expect(index.keys.last, '6722');
    expect(index['1']!.text, startsWith('حدثنا الحميدي'));
  });

  test('broken bytes throw', () {
    expect(
      () => decodeArabicIndex(Uint8List.fromList([1, 2, 3])),
      throwsA(anything),
    );
  });

  test('one book is open at a time and a missing one is nothing', () async {
    final source = AhadithArabicSearchLocalDataSource();
    final bukhari = source.open('sahih-bukhari');
    final mishkat = source.open('mishkat');
    expect(await mishkat, hasLength(6293));
    expect(await bukhari, hasLength(7276));
    expect(identical(await source.open('mishkat'), await mishkat), isTrue);
    expect(await source.open('no-such-book'), isNull);
  });
}
