import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/ayah_lines.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';

import '../../mushaf_bounds_fixture.dart';

AyahLines? linesOfAyah(int surah, int ayah, {int maxLines = 2}) => ayahLines(
  ayah: AyahIdentifier(surah: surah, ayah: ayah),
  bounds: boundsOf(quran.getPageNumber(surah, ayah)),
  maxLines: maxLines,
);

void main() {
  test('an ayah of two lines is whole and ends with its ornament', () {
    final lines = linesOfAyah(18, 10)!;

    expect(lines.count, 2);
    expect(lines.whole, isTrue);
    expect(lines.slices.where((s) => s.ornament), hasLength(1));
    expect(lines.slices.where((s) => !s.ornament), hasLength(2));
  });

  test('a longer ayah stops at a whole line, without the ornament', () {
    final lines = linesOfAyah(2, 282)!;

    expect(lines.count, 2);
    expect(lines.whole, isFalse);
    expect(lines.slices.every((s) => !s.ornament && s.line != null), isTrue);
  });

  test('every line starts at the same right edge, one line apart', () {
    final lines = linesOfAyah(18, 10)!;
    final [first, second] = [
      for (final s in lines.slices)
        if (!s.ornament) s,
    ];

    expect(first.dst.size, first.src.size);
    expect(second.dst.top - first.dst.top, closeTo(mushafLineHeight, 2));
    expect(lines.width, closeTo(mushafColumnWidth, mushafColumnWidth * .03));
  });

  test('no ayah of the mushaf is left without lines or out of its box', () {
    for (var surah = 1; surah <= quran.totalSurahCount; surah++) {
      for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
        final lines = linesOfAyah(surah, ayah, maxLines: 3)!;
        expect(lines.count, inInclusiveRange(1, 3));
        expect(lines.width, lessThan(mushafColumnWidth * 1.12));
        for (final slice in lines.slices.where((s) => s.ornament)) {
          expect(
            slice.dst.top,
            greaterThanOrEqualTo(-1),
            reason: '$surah:$ayah',
          );
          expect(slice.dst.bottom, lessThanOrEqualTo(lines.height + 1));
        }
      }
    }
  });

  test('an ayah that is not on the page gives nothing', () {
    expect(
      ayahLines(
        ayah: const AyahIdentifier(surah: 2, ayah: 1),
        bounds: boundsOf(294),
        maxLines: 2,
      ),
      isNull,
    );
  });

  group('AyahLinesStore', () {
    var decoded = 0;

    Future<ui.Image> blank(String asset) async {
      decoded++;
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder);
      return recorder.endRecording().toImage(1536, 2795);
    }

    AyahLinesStore store({int capacity = 2}) => AyahLinesStore(
      loadBounds: (page) async => boundsOf(page),
      loadImage: blank,
      capacity: capacity,
    );

    AyahLinesKey key(int surah, int ayah) => (
      ayah: AyahIdentifier(surah: surah, ayah: ayah),
      maxLines: 2,
      width: 300,
      centered: false,
      run: false,
    );

    setUp(() => decoded = 0);

    testWidgets('decodes at display size, once for the same lines', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final lines = store();
        final both = await Future.wait([
          lines.load(key(18, 10)),
          lines.load(key(18, 10)),
        ]);

        expect(both.first!.ink.width, 300);
        expect(decoded, 2);
        expect(lines.peek(key(18, 10)), isNotNull);
        expect(decoded, 2);
      });
    });

    testWidgets('keeps the newest lines only', (tester) async {
      await tester.runAsync(() async {
        final lines = store();
        await lines.load(key(112, 1));
        await lines.load(key(112, 2));
        final first = lines.peek(key(112, 1))!;
        await lines.load(key(112, 3));

        expect(lines.held, 2);
        expect(lines.peek(key(112, 2)), isNull);
        expect(first.ink.debugDisposed, isFalse);
      });
    });

    testWidgets('skips lines nobody waits for, unless another one does', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final lines = store();

        expect(await lines.load(key(112, 1), wanted: () => false), isNull);
        expect(decoded, 0);

        final both = await Future.wait([
          lines.load(key(112, 1), wanted: () => false),
          lines.load(key(112, 1)),
        ]);
        expect(both.last, isNotNull);
      });
    });

    testWidgets('a page that cannot be read gives nothing', (tester) async {
      await tester.runAsync(() async {
        final lines = AyahLinesStore(
          loadBounds: (page) async => boundsOf(page),
          loadImage: (_) async => throw StateError('broken'),
        );

        expect(await lines.load(key(112, 1)), isNull);
        expect(lines.held, 0);
      });
    });
  });

  AyahLines run(int surah, int ayah, int lines) => runLines(
    ayah: AyahIdentifier(surah: surah, ayah: ayah),
    bounds: boundsOf(quran.getPageNumber(surah, ayah)),
    maxLines: lines,
  )!;

  List<int> rowsOf(AyahLines lines) => [for (final s in lines.slices) ?s.line];

  group('a run of whole page lines', () {
    test('goes on across the next ayat, one line apart', () {
      final lines = run(18, 10, 4);
      final rows = rowsOf(lines);

      expect(rows, [rows.first, for (var i = 1; i < 4; i++) rows.first + i]);
      expect(lines.slices.where((s) => s.ornament), isNotEmpty);
    });

    test('the first three lines of al-Fatiha keep their place on the page', () {
      final lines = run(1, 1, 3);
      final ink = [
        for (final s in lines.slices)
          if (!s.ornament) s,
      ];

      expect(lines.count, 3);
      expect({
        for (final s in ink) (s.dst.left - s.src.left).round(),
      }, hasLength(1));
      final middle = [for (final s in ink) s.dst.center.dx];
      expect(middle.reduce((a, b) => a + b) / 3, closeTo(lines.width / 2, 20));
    });

    test('stops at the end of the page and before the next surah title', () {
      for (var surah = 1; surah <= quran.totalSurahCount; surah++) {
        for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
          final lines = run(surah, ayah, 4);
          expect(lines.count, inInclusiveRange(1, 4));
          expect(rowsOf(lines).last, lessThan(15), reason: '$surah:$ayah');
          expect(lines.width, lessThan(mushafColumnWidth * 1.12));
        }
      }
    });
  });
}
