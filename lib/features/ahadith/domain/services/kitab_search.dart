import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';

final _marks = RegExp('[\u0610-\u061A\u0640\u064B-\u065F\u0670\u06D6-\u06ED]');
final _spaces = RegExp(r'\s+');
const _letters = {
  'أ': 'ا',
  'إ': 'ا',
  'آ': 'ا',
  'ٱ': 'ا',
  'ء': '',
  'ؤ': 'و',
  'ئ': 'ي',
  'ى': 'ي',
  'ی': 'ي',
  'ک': 'ك',
  'ة': 'ه',
};
final _variants = RegExp('[${_letters.keys.join()}]');

String foldName(String name) => toAsciiDigits(name)
    .replaceAll(_marks, '')
    .replaceAllMapped(_variants, (m) => _letters[m[0]]!)
    .replaceAll(_spaces, ' ')
    .toLowerCase()
    .trim();

String? hadithNumberIn(String query) {
  final digits = toAsciiDigits(query).trim();
  final number = int.tryParse(digits);
  return number == null || number < 0 ? null : '$number';
}

String _nameKey(String name) => foldName(hadithSearchKey(name));

List<Kitab> searchKutub(List<Kitab> kutub, String query) {
  final folded = _nameKey(query);
  if (folded.isEmpty) return kutub;
  final number = hadithNumberIn(query);
  if (number != null) {
    return [
      for (final kitab in kutub)
        if ('${kitab.number}'.startsWith(number)) kitab,
    ];
  }
  return [
    for (final kitab in kutub)
      if (_nameKey(kitab.chapter.chapterArabic).contains(folded) ||
          _nameKey(kitab.chapter.chapterEnglish).contains(folded))
        kitab,
  ];
}
