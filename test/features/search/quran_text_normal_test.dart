import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran/quran_text_normal.dart';

void main() {
  test('quranTextNormal has every ayah of every surah', () {
    expect(quranTextNormal.length, 114);
    for (var s = 1; s <= 114; s++) {
      expect(
        quranTextNormal[s - 1].length,
        quran.getVerseCount(s),
        reason: 'surah $s',
      );
    }
    expect(quranTextNormal[0][0], 'بسم الله الرحمان الرحيم');
    expect(
      quranTextNormal[1][254],
      startsWith('الله لا الاه الا هو الحي القيوم'),
    );
    expect(quranTextNormal[113][5], 'من الجنه والناس');
  });
}
