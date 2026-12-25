import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/presentation/widgets/place_answer.dart';

import '../../surah/mushaf_bounds_fixture.dart';

void main() {
  test('every ayah of the mushaf is asked for whole', () {
    for (var surah = 1; surah <= quran.totalSurahCount; surah++) {
      for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
        final id = AyahIdentifier(surah: surah, ayah: ayah);
        final printed = boundsOf(
          quran.getPageNumber(surah, ayah),
        ).firstWhere((bound) => bound.ayah == id).lines.length;
        expect(printedLines(id), greaterThanOrEqualTo(printed), reason: '$id');
      }
    }
    expect(printedLines(const AyahIdentifier(surah: 18, ayah: 10)), 3);
  });
}
