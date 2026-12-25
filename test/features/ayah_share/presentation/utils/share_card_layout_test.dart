import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_layout.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';

import '../../../surah/mushaf_bounds_fixture.dart';
import '../../share_card_fixture.dart';

void main() {
  test('6:31 lays out three rows that start at the right margin', () {
    final layout = layoutFor(6, 31);
    expect(layout.rows, hasLength(3));
    expect(layout.scale, closeTo(0.7977, 1e-3));
    expect(layout.height, closeTo(3 * layout.pitch, 1e-6));
    for (final (i, row) in layout.rows.indexed) {
      expect(row.coreRight, 1026);
      expect(row.top, closeTo(i * layout.pitch, 1e-6));
      expect(row.coreLeft, greaterThanOrEqualTo(shareCardMargin - 1));
    }
  });

  test('2:282 stacks fifteen rows', () {
    final layout = layoutFor(2, 282);
    expect(layout.rows, hasLength(15));
    expect(layout.height, closeTo(15 * layout.pitch, 1e-6));
  });

  test('16:127 carries its rosette tail on the previous row and refits', () {
    final layout = layoutFor(16, 127);
    final last = layout.rows.last;
    expect(layout.rows, hasLength(2));
    expect(layout.mergedTail, isTrue);
    expect(layout.scale, lessThan(layoutFor(6, 31).scale));
    final accent = layout.slices.singleWhere((s) => s.ornament);
    expect(accent.dst.top, greaterThanOrEqualTo(last.top));
    expect(accent.dst.bottom, lessThanOrEqualTo(last.top + layout.pitch + 1));
    expect(accent.dst.left, lessThan(last.coreLeft));
    expect(last.coreLeft, closeTo(shareCardMargin, 0.5));
    expect(last.coreRight, 1026);
  });

  test('a short ayah starts at the right and knows its way to the centre', () {
    final layout = layoutFor(108, 1);
    final row = layout.rows.single;
    expect(row.coreRight, 1026);
    expect(row.coreLeft, greaterThan(200));
    expect(
      (row.coreLeft + row.coreRight) / 2 + layout.toCentre,
      closeTo(540, 0.5),
    );
  });

  test('ink rows cut their whole line window and keep the row pitch', () {
    final layout = layoutFor(6, 31);
    final rects = linesOf(6, 31);
    final ink = layout.slices.where((s) => !s.ornament).toList();
    expect(ink, hasLength(3));
    for (final (i, slice) in ink.indexed) {
      final edges = rowEdges(rects[i], pageRectsOf(131));
      final cell = rowSource(rects[i], edges);
      expect(slice.line, gridLineOf(rects[i]));
      expect(slice.src, lineInkSource(rects[i], edges));
      expect(
        slice.dst.top,
        closeTo(
          layout.rows[i].top + (slice.src.top - cell.top) * layout.scale,
          1e-6,
        ),
      );
      expect(slice.dst.height, closeTo(slice.src.height * layout.scale, 1e-6));
    }
  });

  test("only the ayah's last line has an accent slice", () {
    final accents = layoutFor(6, 31).slices.where((s) => s.ornament);
    final rect = linesOf(6, 31).last;
    expect(
      accents.single.src,
      accentSource(rect, rowEdges(rect, pageRectsOf(131))),
    );
  });

  test('every ayah lays out inside the margins', () {
    var maxRows = 0;
    for (var surah = 1; surah <= 114; surah++) {
      for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
        final layout = layoutFor(surah, ayah);
        expect(layout.scale.isFinite, isTrue);
        expect(layout.height, isPositive);
        for (final row in layout.rows) {
          expect(
            row.coreLeft,
            greaterThan(shareCardMargin * .6),
            reason: '$surah:$ayah',
          );
        }
        if (layout.rows.length > maxRows) maxRows = layout.rows.length;
      }
    }
    expect(maxRows, 15);
  });
}
