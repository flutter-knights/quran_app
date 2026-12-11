// Asserts the bounds JSONs cover every (surah, ayah) once and the page images
// are 1208 16-level WebPs.
//
//   flutter test test/tools/verify_mushaf_assets_test.dart

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/constants/assets_dir.dart';

Future<int> _offLevelAlpha(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final rgba = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  var count = 0;
  for (var i = 3; i < rgba.length; i += 4) {
    if (rgba[i] % 17 != 0) count++;
  }
  return count;
}

void main() {
  test('every (surah, ayah) is covered exactly once', () {
    final seen = <String>{};
    for (var page = 1; page <= 604; page++) {
      final path =
          'assets/mushaf/bounds/page_${page.toString().padLeft(3, '0')}.json';
      final raw = File(path).readAsStringSync();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final ayahs = (data['ayahs'] as List).cast<Map<String, dynamic>>();
      for (final a in ayahs) {
        final surah = a['surah'] as int;
        final ayah = a['ayah'] as int;
        if (ayah == 0) continue; // basmala entries — not verse-indexed
        final key = '$surah:$ayah';
        expect(
          seen.contains(key),
          isFalse,
          reason: 'duplicate $key on page $page',
        );
        seen.add(key);
      }
    }

    final expected = <String>{};
    for (var s = 1; s <= 114; s++) {
      for (var a = 1; a <= quran.getVerseCount(s); a++) {
        expected.add('$s:$a');
      }
    }

    final missing = expected.difference(seen);
    expect(missing, isEmpty, reason: 'missing ayahs: ${missing.take(10)}');
    final extra = seen.difference(expected);
    expect(extra, isEmpty, reason: 'unexpected ayahs: ${extra.take(10)}');
  });

  test('pages are 1208 WebP files under 110 MB', () {
    final files = Directory(
      'assets/mushaf/pages',
    ).listSync().whereType<File>().toList();
    expect(files.where((f) => f.path.endsWith('.png')), isEmpty);
    expect(files.where((f) => f.path.endsWith('.webp')).length, 1208);
    expect(
      files.fold(0, (sum, f) => sum + f.lengthSync()),
      lessThan(110000000),
    );
  });

  testWidgets('sampled accent layers are quantised to 16 levels', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final page in [1, 2, 187, 300, 604]) {
        expect(
          await _offLevelAlpha(AssetsDir.mushafPageAccent(page)),
          0,
          reason: 'page $page',
        );
      }
    });
  });
}
