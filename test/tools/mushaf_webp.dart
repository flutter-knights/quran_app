import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

Uint8List quantizeAlpha(Uint8List rgba) {
  final out = Uint8List(rgba.length);
  for (var i = 3; i < rgba.length; i += 4) {
    out[i] = (rgba[i] / 17).round() * 17;
  }
  return out;
}

Future<void> writeMushafWebp(
  Uint8List rgba,
  int width,
  int height,
  File out, {
  String cwebp = 'cwebp',
}) async {
  final dir = await Directory.systemTemp.createTemp('mushaf_webp');
  try {
    final pam = File('${dir.path}/page.pam');
    final sink = pam.openWrite()
      ..add(
        ascii.encode(
          'P7\nWIDTH $width\nHEIGHT $height\nDEPTH 4\nMAXVAL 255\n'
          'TUPLTYPE RGB_ALPHA\nENDHDR\n',
        ),
      )
      ..add(rgba);
    await sink.close();
    final ProcessResult result;
    try {
      result = await Process.run(cwebp, [
        '-quiet',
        '-lossless',
        '-q',
        '100',
        '-m',
        '6',
        pam.path,
        '-o',
        out.path,
      ]);
    } on ProcessException {
      throw StateError('$cwebp not found: brew install webp');
    }
    if (result.exitCode != 0) {
      throw StateError('$cwebp failed: ${result.stderr}');
    }
  } finally {
    await dir.delete(recursive: true);
  }
}
