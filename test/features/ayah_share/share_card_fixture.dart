import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/ayah_share/domain/entities/share_card_content.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_layout.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

import '../surah/mushaf_bounds_fixture.dart';

ShareCardLayout layoutFor(int surah, int ayah) => shareCardLayout(
  ayah: AyahIdentifier(surah: surah, ayah: ayah),
  pageBounds: boundsOf(quran.getPageNumber(surah, ayah)),
);

ShareCardContent contentFor(int surah, int ayah) {
  final page = quran.getPageNumber(surah, ayah);
  return ShareCardContent(
    ayah: AyahIdentifier(surah: surah, ayah: ayah),
    page: page,
    pageBounds: boundsOf(page),
  );
}

class Pixels {
  Pixels._(this.width, this.height, this._raw);

  final int width;
  final int height;
  final ByteData _raw;

  static Future<Pixels> of(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final raw = (await image.toByteData())!;
    final pixels = Pixels._(image.width, image.height, raw);
    image.dispose();
    return pixels;
  }

  ui.Color at(int x, int y) {
    final i = (y * width + x) * 4;
    return ui.Color.fromARGB(
      _raw.getUint8(i + 3),
      _raw.getUint8(i),
      _raw.getUint8(i + 1),
      _raw.getUint8(i + 2),
    );
  }

  ui.Rect? boundsOf(ui.Color color, {ui.Rect? within, int tolerance = 2}) {
    final area =
        within ?? ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
    final want = color.toARGB32();
    ui.Rect? found;
    for (var y = area.top.floor(); y < area.bottom; y++) {
      for (var x = area.left.floor(); x < area.right; x++) {
        final got = at(x, y).toARGB32();
        final near = [16, 8, 0].every(
          (s) => ((got >> s & 255) - (want >> s & 255)).abs() <= tolerance,
        );
        if (!near) continue;
        final cell = ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
        found = found?.expandToInclude(cell) ?? cell;
      }
    }
    return found;
  }
}
