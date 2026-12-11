import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

class AhadithHelpers {
  static final RegExp _diacriticsRegex = RegExp(
    r'[\u064B-\u0652\u06D6-\u06ED\u0640]',
  );
  static String cleanArabicQuery(String input) {
    if (input.isEmpty) return input;
    String result = input.replaceAll(_diacriticsRegex, '');
    result = result.replaceAll(RegExp(r'[أإآ]'), 'ا');
    result = result.replaceAll('ة', 'ه');
    result = result.replaceAll('ى', 'ي');

    return result.trim();
  }

  static int compareHadithNumbers(String a, String b) {
    final numA = int.tryParse(a.split(',').first.trim());
    final numB = int.tryParse(b.split(',').first.trim());
    if (numA != null && numB != null) return numA.compareTo(numB);
    return a.compareTo(b);
  }

  static List<Hadith> sortHadiths(List<Hadith> list) {
    list.sort((a, b) => compareHadithNumbers(a.hadithNumber, b.hadithNumber));
    return list;
  }

  static bool isArabic(String text) {
    final arabicRegex = RegExp(r'[\u0600-\u06FF]');
    return arabicRegex.hasMatch(text);
  }
}
