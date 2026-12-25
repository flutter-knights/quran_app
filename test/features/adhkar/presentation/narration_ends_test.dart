import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/features/adhkar/presentation/utils/narration_ends.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/ayah_lines.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

import '../../surah/mushaf_bounds_fixture.dart';
import '../adhkar_fixture.dart';

void main() {
  final narrated = [
    for (final category in allAdhkar)
      for (final dhikr in category.items)
        if (dhikr.skip > 0) dhikr,
  ];

  test('every du\'a with narration words has a place where they end', () {
    expect(narrationEnds.keys.toSet(), {for (final d in narrated) d.id});
  });

  testWidgets('each place falls between two words of the page art', (
    tester,
  ) async {
    for (final dhikr in narrated) {
      final (:line, :at) = narrationEnds[dhikr.id]!;
      final verse = dhikr.passages.first.first;
      final page = quran.getPageNumber(verse.surah, verse.ayah);
      final lines = ayahLines(
        ayah: AyahIdentifier(surah: verse.surah, ayah: verse.ayah),
        bounds: boundsOf(page),
        maxLines: 99,
      )!;
      expect(line, lessThan(lines.count), reason: dhikr.id);
      if (at == 1) continue;
      final (:src, :dst, ornament: _, line: _) = lines.slices
          .where((slice) => !slice.ornament)
          .elementAt(line);
      final x = lines.width * (1 - at) - dst.left + src.left;
      final (pixels, width, height) = (await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(
          File(AssetsDir.mushafPage(page)).readAsBytesSync(),
        );
        final image = (await codec.getNextFrame()).image;
        final data = await image.toByteData();
        return (data!, image.width, image.height);
      }))!;
      final scale = width / mushafPageSize.width;
      int inkAt(double x) {
        final column = (x * scale).round();
        final from = ((src.top + src.height * .3) * scale).round();
        final to = ((src.top + src.height * .7) * scale).round();
        var ink = 0;
        for (var row = from; row < to && row < height; row++) {
          if (pixels.getUint8((row * width + column) * 4 + 3) > 80) ink++;
        }
        return ink;
      }

      expect(
        [for (var dx = -4.0; dx <= 4; dx++) inkAt(x + dx)].reduce(min),
        lessThan(5),
        reason: dhikr.id,
      );
    }
  });
}
