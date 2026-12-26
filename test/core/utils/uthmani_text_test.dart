import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/utils/uthmani_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Tanzil file is whole and carries its licence', () async {
    final data = await rootBundle.load(uthmaniTextAsset);
    expect(data.lengthInBytes, 1396684);
    final text = await rootBundle.loadString(uthmaniTextAsset);
    expect(text, contains('Tanzil Quran Text (Uthmani, Version 1.1)'));
    expect(text, contains('CHANGING IT IS NOT ALLOWED'));
    final counts = <int, int>{};
    for (final line in text.split('\n')) {
      if (line.split('|') case [final surah, final ayah, final verse]) {
        counts[int.parse(surah)] = int.parse(ayah);
        expect(verse.trim(), isNotEmpty);
      }
    }
    expect(counts, {
      for (var surah = 1; surah <= 114; surah++)
        surah: quran.getVerseCount(surah),
    });
    expect(counts.values.reduce((a, b) => a + b), 6236);
  });

  test('an ayah comes back as the file has it', () async {
    final text = await rootBundle.loadString(uthmaniTextAsset);
    for (final (surah, ayah) in [(1, 1), (2, 255), (9, 1), (114, 6)]) {
      expect(
        text,
        contains('$surah|$ayah|${await uthmaniText(surah, ayah)}\n'),
      );
    }
  });

  test('the basmala before a surah is not part of its first ayah', () async {
    final basmala = (await uthmaniText(1, 1)).split(' ');
    for (var surah = 2; surah <= 114; surah++) {
      final first = await uthmaniText(surah, 1);
      expect(first, isNotEmpty);
      expect(first.split(' ').skip(1).take(3), isNot(basmala.skip(1)));
    }
    expect((await uthmaniText(2, 1)).split(' '), hasLength(1));
  });
}
