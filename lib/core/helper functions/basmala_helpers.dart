import 'package:quran/quran.dart' as quran;

bool surahHasBasmala(int surah) => surah != 1 && surah != 9;

String verseWithoutBasmala(int surah, int ayah) {
  final verse = quran.getVerse(surah, ayah);
  if (ayah != 1 || !surahHasBasmala(surah)) return verse;
  return verse.split(RegExp(r'\s+')).skip(4).join(' ').trim();
}
