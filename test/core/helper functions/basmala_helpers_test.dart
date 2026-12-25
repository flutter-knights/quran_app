import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';

void main() {
  test('every surah except 1 and 9 has a basmala', () {
    expect(surahHasBasmala(1), isFalse);
    expect(surahHasBasmala(9), isFalse);
    expect(surahHasBasmala(2), isTrue);
    expect(surahHasBasmala(114), isTrue);
  });

  test('a first verse loses the basmala the package puts in front of it', () {
    expect(verseWithoutBasmala(112, 1), startsWith('قُلْ هُوَ'));
    expect(verseWithoutBasmala(1, 1), quran.getVerse(1, 1));
    expect(verseWithoutBasmala(2, 255), quran.getVerse(2, 255));
  });
}
