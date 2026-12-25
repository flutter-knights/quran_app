import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';
import 'package:quran_app/features/ahadith/domain/services/kitab_search.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/domain/services/surah_names.dart';

enum _Kind { surah, ayah, page, juz }

const _kinds = {
  'سوره': _Kind.surah,
  'السوره': _Kind.surah,
  'surah': _Kind.surah,
  'sura': _Kind.surah,
  'surat': _Kind.surah,
  'chapter': _Kind.surah,
  'ايه': _Kind.ayah,
  'الايه': _Kind.ayah,
  'ayah': _Kind.ayah,
  'aya': _Kind.ayah,
  'verse': _Kind.ayah,
  'صفحه': _Kind.page,
  'الصفحه': _Kind.page,
  'page': _Kind.page,
  'جز': _Kind.juz,
  'الجز': _Kind.juz,
  'juz': _Kind.juz,
};
const _joining = {'من', 'رقم', 'of', 'number', 'no'};
const _books = {
  'بخاري': 'sahih-bukhari',
  'bukhari': 'sahih-bukhari',
  'مسلم': 'sahih-muslim',
  'muslim': 'sahih-muslim',
  'ترمذي': 'al-tirmidhi',
  'tirmidhi': 'al-tirmidhi',
  'داود': 'abu-dawood',
  'dawood': 'abu-dawood',
  'dawud': 'abu-dawood',
  'ماجه': 'ibn-e-majah',
  'majah': 'ibn-e-majah',
  'نسايي': 'sunan-nasai',
  'nasai': 'sunan-nasai',
  'مشكاه': 'mishkat',
  'mishkat': 'mishkat',
};
const _aroundBooks = {
  'صحيح',
  'سنن',
  'جامع',
  'ابي',
  'ابو',
  'ابن',
  'حديث',
  'الحديث',
  'مصابيح',
  'sahih',
  'sunan',
  'jami',
  'abi',
  'abu',
  'ibn',
  'al',
  'an',
  'at',
  'hadith',
  'masabih',
};

const _introduction = {'مقدمه', 'introduction'};

final _apostrophes = RegExp("['’‘ʼ`]");
final _tokens = RegExp(r'\d+|[^\d\s:/\-–.,،؛()«»]+');
final _digits = RegExp(r'^\d+$');
final _article = RegExp('^ال');

Place? parsePlace(String query, {String? bookSlug}) {
  final numbers = <int>[];
  final words = <String>[];
  for (final match in _tokens.allMatches(
    toAsciiDigits(query.replaceAll(_apostrophes, '')),
  )) {
    final token = match[0]!;
    _digits.hasMatch(token)
        ? numbers.add(int.tryParse(token) ?? quran.totalVerseCount + 1)
        : words.add(foldName(token));
  }
  if (bookSlug != null) {
    if (words.isEmpty && numbers.length == 1) {
      return HadithPlace(bookSlug, '${numbers.single}');
    }
    final place = parsePlace(query);
    return place is HadithPlace && place.bookSlug == bookSlug ? place : null;
  }
  if (numbers.isEmpty) {
    final names = [
      for (final word in words)
        if (!_introduction.contains(word.replaceFirst(_article, ''))) word,
    ];
    final slug = names.length < words.length ? _book(names) : null;
    return slug == null
        ? _named(withoutSurahWord(query))
        : HadithPlace(slug, '0');
  }
  final kind = words.map((word) => _kinds[word]).nonNulls.firstOrNull;
  final names = [
    for (final (i, word) in words.indexed)
      if (_kinds[word] == null && !_joining.contains(word) ||
          i > 0 && word == 'sura')
        word,
  ];
  final number = numbers.first;
  if (names.isEmpty && numbers.length == 2) {
    return kind == _Kind.page || kind == _Kind.juz
        ? null
        : _ayah(number, numbers.last);
  }
  if (numbers.length > 1) return null;
  if (names.isNotEmpty) {
    if (_book(names) case final slug?) return HadithPlace(slug, '$number');
    final named = surahsNamed(names.join(' ')).surahs;
    return named.length == 1 ? _ayah(named.single, number) : null;
  }
  return switch (kind) {
    null when words.isNotEmpty => null,
    null when _within(number, quran.totalPagesCount) => NumberPlace(number),
    _Kind.ayah => null,
    _Kind.page when _within(number, quran.totalPagesCount) => PagePlace(number),
    _Kind.page => const OutOfRangePlace(page: true),
    _Kind.juz when _within(number, quran.totalJuzCount) => JuzPlace(number),
    _Kind.surah when _within(number, quran.totalSurahCount) => SurahPlace(
      number,
    ),
    _ => const OutOfRangePlace(),
  };
}

bool _within(int number, int last) => number > 0 && number <= last;

Place _ayah(int surah, int ayah) => !_within(surah, quran.totalSurahCount)
    ? const OutOfRangePlace()
    : _within(ayah, quran.getVerseCount(surah))
    ? AyahPlace(AyahIdentifier(surah: surah, ayah: ayah))
    : AyahBeyondPlace(surah);

Place? _named(String name) {
  final (:exact, :surahs) = surahsNamed(name);
  return surahs.isEmpty
      ? null
      : exact
      ? SurahPlace(surahs.single, named: true)
      : SurahsPlace(surahs);
}

String? _book(List<String> names) {
  String? found;
  for (final name in names) {
    final bare = name.replaceFirst(_article, '');
    if (_books[bare] case final slug?) {
      found = slug;
    } else if (!_aroundBooks.contains(name) && !_aroundBooks.contains(bare)) {
      return null;
    }
  }
  return found;
}
