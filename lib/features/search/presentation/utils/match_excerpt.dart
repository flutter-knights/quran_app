import 'package:quran_app/features/ahadith/presentation/utils/hadith_wording.dart';
import 'package:quran_app/features/search/domain/services/match_words.dart';

typedef Excerpt = ({List<String> words, Set<int> matched, bool cut});

const _context = 10;
const _enough = 40;
final _opening = RegExp('^[«"“(]');
final _closing = RegExp('[»"”]');
final _clauseEnd = RegExp('[،؛:.؟!,;?]\$');

Excerpt matchExcerpt(String text, String query) {
  final all = _words(readable(text));
  final matched = KeyedWords(all).matched(query);
  if (matched.isEmpty) {
    return (
      words: _words(excerptOf(text)).take(_enough).toList(),
      matched: const {},
      cut: false,
    );
  }
  final from = _start(all, matched.reduce((a, b) => a < b ? a : b));
  return (
    words: all.skip(from).take(_enough).toList(),
    matched: {for (final at in matched) at - from},
    cut: from > 0 && !_opening.hasMatch(all[from]),
  );
}

List<String> _words(String text) => text.split(RegExp(r'[ \n]+'));

int _start(List<String> words, int match) {
  if (match <= _context) return 0;
  final near = match - _context;
  for (var i = match; i >= near; i--) {
    if (_opening.hasMatch(words[i])) return i;
    if (i < match && _closing.hasMatch(words[i])) break;
  }
  for (var i = match; i >= near; i--) {
    if (_clauseEnd.hasMatch(words[i - 1])) return i;
  }
  return wholeWords(words.sublist(0, match + 1), near);
}

int wholeWords(List<String> words, int count) =>
    cutAt(words, count).split(' ').length;
