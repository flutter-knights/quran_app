import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/place_on_line.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/surah_match.dart';

import '../player_harness.dart';

void main() {
  test('the line runs from the first ayah to the last', () {
    expect(PlaceOnLine.inSurah(id(18, 1)).at, 0);
    expect(PlaceOnLine.inSurah(id(18, 110)).at, 1);
    expect(PlaceOnLine.inSurah(id(1, 0)).at, 0);
  });

  test('a round ayah near the middle is named', () {
    expect(PlaceOnLine.inSurah(id(18, 10)).middle!.ayah, 50);
    expect(PlaceOnLine.inSurah(id(2, 10)).middle!.ayah, 125);
    expect(PlaceOnLine.inSurah(id(108, 1)).middle, isNull);
  });

  test('ticks stay between the ends for every surah', () {
    for (var surah = 1; surah <= 114; surah++) {
      final place = PlaceOnLine.inSurah(id(surah, 1));
      expect(place.ticks.length, lessThan(14), reason: '$surah');
      expect(
        place.ticks.every((t) => t >= 0 && t <= 1),
        isTrue,
        reason: '$surah',
      );
    }
  });

  test('a repeated passage has its own line', () {
    final state = listening(
      ayah: id(18, 11),
    ).copyWith(rangeStart: id(18, 10), rangeEnd: id(18, 13), rangeRepeat: 3);
    expect(PlaceOnLine.of(state, id(18, 11)).at, closeTo(1 / 3, .001));
    expect(PlaceOnLine.of(state, id(18, 13)).at, 1);
    expect(
      PlaceOnLine.inPassage(id(18, 1), id(17, 110), id(18, 2)).at,
      .5 + 1 / 6,
    );
    expect(PlaceOnLine.inPassage(id(2, 5), id(2, 5), id(2, 5)).at, 1);
  });

  test('a surah is found by its name, bare name or number', () {
    expect(surahMatches(21, 'انبياء'), isTrue);
    expect(surahMatches(18, 'kahf'), isTrue);
    expect(surahMatches(18, '١٨'), isTrue);
    expect(surahMatches(118 % 100, '1'), isFalse);
    expect(surahMatches(5, ' '), isTrue);
  });
}
