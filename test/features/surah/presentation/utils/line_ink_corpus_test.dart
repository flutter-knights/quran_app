import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

import '../../mushaf_bounds_fixture.dart';

const _width = 1536;

typedef _LineInk = ({int top, Uint32List pixels});

Future<Uint32List> _page(int page) => _layer(AssetsDir.mushafPage(page));

Future<Uint32List> _layer(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final rgba = (await image.toByteData())!;
  image.dispose();
  return rgba.buffer.asUint32List();
}

_LineInk _lineInk(Uint32List page, int line) {
  final band = gridBand(line);
  final top = band.top - mushafInkMargin;
  final pixels = page.sublist(
    top * _width,
    (band.bottom + mushafInkMargin) * _width,
  );
  keepLineInk(pixels.buffer.asByteData(), _width, line: line, top: top);
  return (top: top, pixels: pixels);
}

List<_LineInk> _lines(Uint32List page) => [
  for (var line = 0; line < 15; line++) _lineInk(page, line),
];

bool _kept(_LineInk ink, int x, int y) =>
    ink.pixels[(y - ink.top) * _width + x] >>> 24 != 0;

Rect? _inkBounds(Uint32List pixels) {
  var left = _width, top = -1, right = -1, bottom = -1;
  for (var i = 0; i < pixels.length; i++) {
    if (pixels[i] >>> 24 == 0) continue;
    final x = i % _width;
    final y = i ~/ _width;
    if (top < 0) top = y;
    bottom = y;
    left = math.min(left, x);
    right = math.max(right, x);
  }
  if (top < 0) return null;
  return Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right + 1.0,
    bottom + 1.0,
  );
}

void main() {
  testWidgets(
    'every ink pixel near a line edge goes to exactly one line, every basmala keeps its own peak, and every alpha is a 16-level value',
    (tester) async {
      await tester.runAsync(() async {
        final failures = <String>[];
        var basmalas = 0;
        for (var page = 1; page <= 604 && failures.length < 20; page++) {
          final pixels = await _page(page);
          for (final p in pixels) {
            if ((p >>> 24) % 17 != 0) {
              failures.add(
                'page $page alpha ${p >>> 24} is not a 16-level value',
              );
              break;
            }
          }
          final lines = _lines(pixels);
          for (final (line, ink) in lines.indexed) {
            final last = ink.pixels.length - _width;
            for (var x = 0; x < _width; x++) {
              if (ink.pixels[x] != 0 || ink.pixels[last + x] != 0) {
                failures.add('page $page line $line reaches its window edge');
                break;
              }
            }
          }
          for (final unit in boundsOf(page).where((b) => b.ayah.ayah == 0)) {
            basmalas++;
            final rect = unit.lines.single;
            final ink = lines[gridLineOf(rect)];
            var peak = 0;
            final left = (rect.x * _width).floor();
            final right = ((rect.x + rect.w) * _width).ceil();
            for (var y = 0; y < ink.pixels.length ~/ _width; y++) {
              for (var x = left; x < right; x++) {
                peak = math.max(peak, ink.pixels[y * _width + x] >>> 24);
              }
            }
            if (peak != 153) {
              failures.add('surah ${unit.ayah.surah} basmala peaks at $peak');
            }
          }
          for (var line = 1; line < 15; line++) {
            final edge = gridBand(line).top;
            for (
              var y = edge - mushafInkMargin;
              y < edge + mushafInkMargin;
              y++
            ) {
              for (var x = 0; x < _width; x++) {
                if (pixels[y * _width + x] >>> 24 == 0) continue;
                final above = _kept(lines[line - 1], x, y);
                final below = _kept(lines[line], x, y);
                if (above == below) {
                  failures.add(
                    'page $page ($x, $y): above $above, below $below',
                  );
                }
              }
            }
          }
        }
        expect(failures, isEmpty);
        expect(basmalas, 112);
      });
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets('every ink and accent layer fits inside the reader window', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const window = Rect.fromLTRB(
        PageCrop.side,
        PageCrop.top,
        1536 - PageCrop.side,
        PageCrop.bottom,
      );
      final outside = <String>[];
      for (var page = 1; page <= 604; page++) {
        for (final path in [
          AssetsDir.mushafPage(page),
          AssetsDir.mushafPageAccent(page),
        ]) {
          final bounds = _inkBounds(await _layer(path));
          if (bounds != null && window.intersect(bounds) != bounds) {
            outside.add('$path $bounds');
          }
        }
      }
      expect(outside, isEmpty);
    });
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('a cut row keeps its own marks and drops the next line', (
    tester,
  ) async {
    await tester.runAsync(() async {
      int inkIn(_LineInk ink, Rect area) {
        var count = 0;
        for (var y = area.top.round(); y < area.bottom; y++) {
          for (var x = area.left.round(); x < area.right; x++) {
            if (ink.pixels[(y - ink.top) * _width + x] >>> 24 > 60) count++;
          }
        }
        return count;
      }

      final first = linesOf(3, 123).first;
      final firstCell = rowSource(first, rowEdges(first, pageRectsOf(66)));
      final page66 = _lines(await _page(66));
      expect(
        inkIn(
          page66[gridLineOf(first)],
          Rect.fromLTRB(
            firstCell.left,
            firstCell.top - 25,
            firstCell.right,
            firstCell.top + 1,
          ),
        ),
        greaterThan(30),
        reason: 'the pause mark over أذلة straddles the old crop top',
      );

      final last = linesOf(2, 136).last;
      final lastCell = rowSource(last, rowEdges(last, pageRectsOf(21)));
      final next = linesOf(2, 137).first;
      expect(gridLineOf(next), gridLineOf(last) + 1);
      final page21 = _lines(await _page(21));
      final seam = Rect.fromLTRB(
        lastCell.left,
        lastCell.bottom - 2,
        lastCell.right,
        lastCell.bottom,
      );
      expect(inkIn(page21[gridLineOf(last)], seam), 0);
      expect(inkIn(page21[gridLineOf(next)], seam), greaterThan(30));
      expect(mushafPageSize.width, _width);
    });
  });
}
