import 'package:quran_app/core/helper%20functions/arabic_normalizer.dart';
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';

const _marks = '[\u064B-\u065F\u0670\u06D6-\u06ED]*';
const _alef = '[\u0627\u0623\u0625\u0622\u0671]';
const _join = '\u0001 ';
const softAlef = '\u0002';

final _letter = RegExp(r'\p{L}', unicode: true);
final _arabic = RegExp('[\u0621-\u064A]');
final _apostrophes = RegExp("['’‘ʼʿʾ`]");
final _quoteAfterArabic = RegExp("(?<=[\u0621-\u065F])['’‘ʼʿʾ`]");
final _separators = RegExp(r'[^\p{L}\p{M}\p{N}\s]+', unicode: true);
final _hamzaOnLetter = RegExp('[\u0624\u0626]');
final _wawAsAlef = RegExp('و\u0670|(?<=صل|زك|حي)و(?=ة)');
final _dawud = RegExp('د$_marks[\u0627\u0670]$_marksو$_marks(?=د)');
final _prefix = RegExp('(?<!\\S)(?:[وفبكلس]$_marks)+(?=$_alef)');
final _article = RegExp('(?<!\\S)$_alef$_marksل$_marks(?=$_alef)');
final _innerAlef = RegExp('(?<=\\S)(?:$_alef|\u0670)');
final _alefAfterPrefix = RegExp('^([وفبكلس]+)ا');
final _betweenWords = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
final _joinedCall = RegExp(r'^يا(?=\S)');

bool isShortWord(String key) => key.length <= 2;

bool hasLetters(String text) => _letter.hasMatch(text);

bool hasArabic(String text) => _arabic.hasMatch(text);

String _plain(String text) => spellOut(
  text,
).replaceAll(_quoteAfterArabic, ' ').replaceAll(_apostrophes, '');

String textKey(String text) => normalizeArabic(
  _plain(text)
      .replaceAll(_separators, ' ')
      .replaceAll(_wawAsAlef, 'ا')
      .replaceAllMapped(_dawud, (m) => '${m[0]}و')
      .replaceAllMapped(_prefix, (m) => '${m[0]}$_join')
      .replaceAllMapped(_article, (m) => '${m[0]}$_join')
      .replaceAll(_innerAlef, softAlef),
).replaceAll(_join, '').replaceAll(_hamzaOnLetter, 'ء');

String searchKey(String text) => textKey(text).replaceAll(softAlef, '');

List<String> wordsOf(String query) => ({
  for (final word in _plain(query).split(_betweenWords)) textKey(word): word,
}..remove('')).values.toList();

List<String> longWords(String query) => [
  for (final word in wordsOf(query))
    if (!isShortWord(textKey(word))) word,
];

Set<String> keyForms(String query) {
  final key = searchKey(query);
  final plain = key.replaceFirstMapped(_alefAfterPrefix, (m) => m[1]!);
  final called = searchKey(query.trim().replaceFirst(_joinedCall, 'يا '));
  return {
    key,
    if (!isShortWord(plain.split(' ').first)) plain,
    if (called != key) ...{' $called', ' و$called'},
  };
}
