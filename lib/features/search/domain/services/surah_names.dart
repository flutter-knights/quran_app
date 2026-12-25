import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/ahadith/domain/services/kitab_search.dart';

typedef _Names = ({Set<String> whole, Set<String> bare, List<String> meaning});

final _arabicArticle = RegExp('^ال(?=[^ ])');
final _family = RegExp('^ال ');
final _latinArticle = RegExp('^(a[ndrstz]|al|ash|ath|adh)[ -]+(?=[a-z])');
final _surahWord = RegExp(
  r'^(?:(?:ال)?سور[ةه]|sura[ht]?)(?:\s+|$)',
  caseSensitive: false,
);
final _notLatin = RegExp('[^a-z0-9]');
final _twice = RegExp(r'(.)\1+');
final _lastH = RegExp(r'(?<=..a)h$');
final _the = RegExp('^the +');

final List<_Names> _surahs = [
  for (var surah = 1; surah <= quran.totalSurahCount; surah++)
    _namesOf(
      quran.getSurahNameArabic(surah),
      quran.getSurahName(surah),
      quran.getSurahNameEnglish(surah),
    ),
];

_Names _namesOf(String arabic, String latin, String meaning) {
  final ar = foldName(arabic);
  final en = latin.toLowerCase();
  return (
    whole: {ar, ar.replaceFirst(_family, ''), _sound(en)},
    bare: {_bareArabic(ar), _sound(_bareLatin(en))},
    meaning: meaning.toLowerCase().replaceFirst(_the, '').split(' '),
  );
}

String _bareArabic(String name) => name.replaceFirst(_arabicArticle, '');

String _bareLatin(String name) => name.replaceFirst(_latinArticle, '');

String _sound(String latin) => latin
    .replaceAll(_notLatin, '')
    .replaceAll('sh', 's')
    .replaceAll('dh', 'd')
    .replaceAll('ee', 'i')
    .replaceAll('oo', 'u')
    .replaceAllMapped(_twice, (m) => m[1]!)
    .replaceFirst(_lastH, '');

String withoutSurahWord(String query) =>
    query.trim().replaceFirst(_surahWord, '');

bool isArticle(String query) =>
    const {'ال', 'ا', 'al', 'the'}.contains(foldName(query));

({bool exact, List<int> surahs}) surahsNamed(String query) {
  final folded = foldName(query);
  final bare = {_bareArabic(folded), _sound(_bareLatin(folded))}..remove('');
  final whole = {folded, _sound(folded)}..remove('');
  final meaning = folded.replaceFirst(_the, '');
  final starts = <int>[];
  if (bare.isEmpty || isArticle(query)) return (exact: false, surahs: starts);
  for (final (i, names) in _surahs.indexed) {
    if (names.whole.any(whole.contains) ||
        names.bare.any(bare.contains) ||
        names.meaning.join(' ') == meaning) {
      return (exact: true, surahs: [i + 1]);
    }
    if (names.bare.any((name) => bare.any(name.startsWith)) ||
        names.whole.any(
          (n) => whole.any((q) => q.length > 3 && n.startsWith(q)),
        ) ||
        meaning.length > 3 && names.meaning.any((n) => n.startsWith(meaning))) {
      starts.add(i + 1);
    }
  }
  return (exact: false, surahs: starts);
}

int? closestSurah(String query) {
  final folded = foldName(withoutSurahWord(query));
  final asked = {folded, _bareArabic(folded), _sound(_bareLatin(folded))}
    ..removeWhere((name) => name.length < 3);
  for (final (i, names) in _surahs.indexed) {
    if ({
      ...names.whole,
      ...names.bare,
    }.any((n) => asked.any((q) => _near(n, q)))) {
      return i + 1;
    }
  }
  return null;
}

bool _near(String a, String b) {
  final (short, long) = a.length <= b.length ? (a, b) : (b, a);
  if (short.length < 3 || long.length - short.length > 1) return false;
  var i = 0;
  while (i < short.length && short[i] == long[i]) {
    i++;
  }
  final rest = short.length == long.length ? i + 1 : i;
  return rest <= short.length
      ? short.substring(rest) == long.substring(i + 1)
      : true;
}
