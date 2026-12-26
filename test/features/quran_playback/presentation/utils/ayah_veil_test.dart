import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/ayah_veil.dart';

import '../../../surah/mushaf_bounds_fixture.dart';

void main() {
  List<Rect> veils(int surah, int ayah) => othersOnAyahLines(
    AyahIdentifier(surah: surah, ayah: ayah),
    boundsOf(quran.getPageNumber(surah, ayah)),
  );

  test('an ayah that opens its line hides only what follows it', () {
    final others = veils(18, 10);
    expect(others, hasLength(1));
    expect(others.single.left, 0);
    expect(others.single.right, inInclusiveRange(.3, .5));
    expect(others.single.bottom, 1);
  });

  test('an ayah in the middle hides what comes before and after', () {
    final others = veils(18, 11);
    expect(others.first.right, 1);
    expect(others.first.top, 0);
    expect(others.last.left, 0);
  });

  test('every veil of a whole surah stays on the lines', () {
    for (var ayah = 1; ayah <= 286; ayah++) {
      for (final veil in veils(2, ayah)) {
        expect(veil.left, lessThan(veil.right), reason: '$ayah');
        expect(veil.left, greaterThanOrEqualTo(0), reason: '$ayah');
        expect(veil.right, lessThanOrEqualTo(1), reason: '$ayah');
      }
    }
  });
}
