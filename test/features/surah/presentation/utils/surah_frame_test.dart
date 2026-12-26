import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_frame.dart';

Future<({Rect ink, ui.Image image, List<int> alpha})> _render(
  Rect frame,
  Size canvas,
) async {
  final recorder = ui.PictureRecorder();
  paintSurahFrame(Canvas(recorder), frame, Colors.black);
  final image = await recorder.endRecording().toImage(
    canvas.width.toInt(),
    canvas.height.toInt(),
  );
  final bytes = (await image.toByteData(
    format: ui.ImageByteFormat.rawRgba,
  ))!.buffer.asUint8List();
  final w = image.width;
  final h = image.height;
  final alpha = [for (var i = 3; i < bytes.length; i += 4) bytes[i]];
  var minX = w, minY = h, maxX = -1, maxY = -1;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (alpha[y * w + x] != 0) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  return (
    ink: Rect.fromLTRB(
      minX.toDouble(),
      minY.toDouble(),
      maxX + 1.0,
      maxY + 1.0,
    ),
    image: image,
    alpha: alpha,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (name, width) in [('pages 1 and 2', 929.0), ('a page', 1222.0)]) {
    group(name, () {
      final frame = Rect.fromLTWH(20, 10, width, 119);
      final k = frame.height / 101;
      late ({Rect ink, ui.Image image, List<int> alpha}) r;
      late int w;

      setUpAll(() async {
        r = await _render(frame, Size(width + 40, 139));
        w = r.image.width;
      });

      int at(double dx, double dy) =>
          r.alpha[(frame.top + dy * k).round() * w +
              (frame.left + dx * k).round()];

      test('ink fills the frame and stays inside it', () {
        expect(r.ink.left, closeTo(frame.left, 1));
        expect(r.ink.right, closeTo(frame.right, 1));
        expect(r.ink.top, closeTo(frame.top, 1));
        expect(r.ink.bottom, closeTo(frame.bottom, 1));
      });

      test('both sides mirror each other', () {
        var inked = 0;
        var different = 0;
        for (var y = 0; y < r.image.height; y++) {
          for (var x = 0; x < w ~/ 2; x++) {
            final a = r.alpha[y * w + x] > 127;
            final b = r.alpha[y * w + (w - 1 - x)] > 127;
            if (a || b) inked++;
            if (a != b) different++;
          }
        }
        expect(different / inked, lessThan(0.02));
      });

      test('the plate is empty and the panels have a light tint', () {
        final units = width / k;
        for (var x = 248.0; x < units - 248; x += 3) {
          for (var y = 14.0; y < 87; y += 3) {
            expect(at(x, y), 0, reason: 'ink at ($x, $y)');
          }
        }
        for (final x in [6.0, units - 6]) {
          expect(at(x, 50), closeTo(17, 1));
        }
      });

      test('the plate leaves room for the widest name', () {
        expect(frame.width - 2 * 238 * k, greaterThan(341));
      });
    });
  }
}
