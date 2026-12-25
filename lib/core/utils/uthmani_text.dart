import 'package:flutter/services.dart';
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';

const uthmaniTextAsset = 'assets/quran/uthmani.txt';

typedef VerseText = String Function(int surah, int ayah);

Future<String> uthmaniText(int surah, int ayah) async =>
    (await loadUthmaniText())(surah, ayah);

Future<VerseText> loadUthmaniText() async {
  final all =
      '\n${await rootBundle.loadString(uthmaniTextAsset, cache: false)}';
  return (surah, ayah) {
    final key = '\n$surah|$ayah|';
    final start = all.indexOf(key) + key.length;
    final verse = all.substring(start, all.indexOf('\n', start));
    return ayah == 1 && surahHasBasmala(surah)
        ? verse.split(' ').skip(4).join(' ')
        : verse;
  };
}
