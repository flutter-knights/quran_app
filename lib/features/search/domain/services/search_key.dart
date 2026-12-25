import 'package:quran_app/core/helper%20functions/arabic_normalizer.dart';

const _marks = '[\u064B-\u065F\u0670\u06D6-\u06ED]*';
const _alef = '[\u0627\u0623\u0625\u0622\u0671]';
const _join = '\u0001 ';

final _arabic = RegExp('[\u0621-\u064A]');
final _apostrophes = RegExp("['’‘ʼʿʾ`]");
final _separators = RegExp(r'[^\p{L}\p{M}\p{N}\s]+', unicode: true);
final _hamzaOnLetter = RegExp('[\u0624\u0626]');
final _prefix = RegExp('(?<!\\S)(?:[وفبكلس]$_marks){1,2}(?=$_alef)');
final _article = RegExp('(?<!\\S)$_alef$_marksل$_marks(?=$_alef)');

bool isShortWord(String word) => word.length <= 2;

bool hasArabic(String text) => _arabic.hasMatch(text);

String searchKey(String text) => normalizeArabic(
  text
      .replaceAll(_apostrophes, '')
      .replaceAll(_separators, ' ')
      .replaceAllMapped(_prefix, (m) => '${m[0]}$_join')
      .replaceAllMapped(_article, (m) => '${m[0]}$_join'),
).replaceAll(_join, '').replaceAll(_hamzaOnLetter, 'ء');
