import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/splash/presentation/widgets/splash_mark.dart';

void main() {
  Future<ByteData> frame(double drawn) async {
    final recorder = ui.PictureRecorder();
    SplashMarkPainter(
      drawn: drawn,
      ink: const Color(0xFF000000),
      dot: const Color(0xFFFF0000),
    ).paint(Canvas(recorder), const Size(318, 106));
    final image = await recorder.endRecording().toImage(318, 106);
    return (await image.toByteData())!;
  }

  int alpha(ByteData data, int x, int y) =>
      data.getUint8((y * 318 + x) * 4 + 3);

  test('the first frame is the mark of the launch screen', () async {
    final first = await frame(0);
    final png = await ui.instantiateImageCodec(
      File(
        'ios/Runner/Assets.xcassets/LaunchMark.imageset/LaunchMark.png',
      ).readAsBytesSync(),
    );
    final launch = (await (await png.getNextFrame()).image.toByteData())!;
    var different = 0;
    for (var y = 0; y < 106; y++) {
      for (var x = 0; x < 318; x++) {
        final inside = x >= 106 && x < 212;
        final expected = inside
            ? launch.getUint8((y * 106 + x - 106) * 4 + 3)
            : 0;
        if ((alpha(first, x, y) - expected).abs() > 64) different++;
      }
    }
    expect(different, lessThan(8));
  });

  test('the line runs in from the right, then the dot lands', () async {
    final half = await frame(.15);
    expect(alpha(half, 316, 74), 255);
    expect(alpha(half, 2, 74), 0);
    expect(alpha(half, 159, 20), 0);
    final last = await frame(1);
    expect(alpha(last, 2, 74), 255);
    expect(alpha(last, 159, 20), 255);
  });
}
