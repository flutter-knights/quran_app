import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_frame.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

import '../../mushaf_bounds_fixture.dart';

void main() {
  test('the page fills the width between the margins and is centred', () {
    final frame = ReaderFrame.page(const Size(360, 640));
    expect(frame.page.width, 308);
    expect(frame.page.aspectRatio, closeTo(PageCrop.window.aspect, 1e-9));
    expect(frame.top, closeTo((640 - frame.page.height) / 2, 1e-9));
  });

  test('a low area shrinks the page to fit whole', () {
    final frame = ReaderFrame.page(const Size(360, 500));
    expect(frame.page.height, closeTo(500, 1e-9));
    expect(frame.top, 0);
  });

  test('scroll pages take the width and stop at the widest page', () {
    expect(ReaderFrame.scroll(const Size(360, 640)).page.width, 308);
    expect(ReaderFrame.scroll(const Size(740, 300)).page.width, 636);
    expect(ReaderFrame.scroll(const Size(1200, 300)).page.width, 640);
  });

  test('lineTop falls between two printed lines', () {
    final frame = ReaderFrame.page(const Size(360, 640));
    final height = frame.page.height;
    for (final page in [3, 50, 294, 440]) {
      for (final bound in boundsOf(page)) {
        for (final rect in bound.lines) {
          final line = gridLineOf(rect).clamp(0, 14);
          final centre = PageCrop.window.toBoxY(rect.y + rect.h / 2, height);
          expect(centre, greaterThan(frame.lineTop(line)));
          expect(centre, lessThan(frame.lineTop(line) + frame.pitch * 1.1));
        }
      }
    }
  });

  test('a cover of n lines ends at the top of a line', () {
    final frame = ReaderFrame.page(const Size(360, 640));
    final cover = frame.coverOf(tafsirLines);
    expect(
      frame.area.height - cover,
      closeTo(
        frame.top + frame.lineTop(mushafLinesPerPage - tafsirLines),
        1e-9,
      ),
    );
  });

  test('a cover that cuts a line grows to hide the whole line', () {
    final frame = ReaderFrame.page(const Size(360, 640));
    expect(frame.fitCover(0), 0);
    expect(frame.linesUnder(frame.coverOf(0) - 20), 0);
    for (final lines in [0, 1, 4]) {
      final cover = frame.coverOf(lines);
      expect(frame.linesUnder(cover), lines);
      expect(frame.fitCover(cover), closeTo(cover, 1e-9));
      expect(frame.linesUnder(cover + 6), lines + 1);
      expect(
        frame.fitCover(cover + 6),
        closeTo(frame.coverOf(lines + 1), 1e-9),
      );
    }
  });
}
