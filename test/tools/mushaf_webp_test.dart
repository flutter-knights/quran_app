import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'mushaf_webp.dart';

void main() {
  test('quantizeAlpha snaps alpha to 16 levels and blacks out RGB', () {
    final out = quantizeAlpha(
      Uint8List.fromList([
        9,
        9,
        9,
        0,
        1,
        2,
        3,
        8,
        0,
        0,
        0,
        9,
        0,
        0,
        0,
        25,
        0,
        0,
        0,
        26,
        0,
        0,
        0,
        153,
        0,
        0,
        0,
        254,
        7,
        7,
        7,
        255,
      ]),
    );
    expect(
      [for (var i = 3; i < out.length; i += 4) out[i]],
      [0, 0, 17, 17, 34, 153, 255, 255],
    );
    expect(
      {
        for (var i = 0; i < out.length; i++)
          if (i % 4 != 3) out[i],
      },
      {0},
    );
  });

  testWidgets('writeMushafWebp round-trips the alpha', (tester) async {
    await tester.runAsync(() async {
      final rgba = quantizeAlpha(
        Uint8List.fromList([
          for (var a = 0; a < 256; a += 5) ...[0, 0, 0, a],
        ]),
      );
      final dir = Directory.systemTemp.createTempSync();
      addTearDown(() => dir.deleteSync(recursive: true));
      final out = File('${dir.path}/t.webp');
      await writeMushafWebp(rgba, rgba.length ~/ 4, 1, out);
      final codec = await ui.instantiateImageCodec(out.readAsBytesSync());
      final image = (await codec.getNextFrame()).image;
      final back = (await image.toByteData())!.buffer.asUint8List();
      expect(
        [for (var i = 3; i < back.length; i += 4) back[i]],
        [for (var i = 3; i < rgba.length; i += 4) rgba[i]],
      );
    });
  }, skip: Process.runSync('which', ['cwebp']).exitCode != 0);

  test('writeMushafWebp names the missing tool', () {
    expect(
      () => writeMushafWebp(
        Uint8List(4),
        1,
        1,
        File('x.webp'),
        cwebp: 'cwebp-missing',
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('brew install webp'),
        ),
      ),
    );
  });
}
