import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/arabic_normalizer.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';

bool surahMatches(int surah, String query) {
  final typed = toAsciiDigits(query.trim());
  if (typed.isEmpty) return true;
  if (int.tryParse(typed) case final number?) return number == surah;
  final name = quran.getSurahNameArabic(surah);
  bool has(String name, String part) => part.isNotEmpty && name.contains(part);
  return has(normalizeArabic(name), normalizeArabic(typed)) ||
      has(_bare(name), _bare(typed)) ||
      has(_latin(quran.getSurahName(surah)), _latin(typed));
}

String _bare(String name) => normalizeArabic(name.replaceFirst('ال', ''));

String _latin(String name) =>
    name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
