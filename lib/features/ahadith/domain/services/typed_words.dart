final particles = 'وفبكل'.codeUnits;

const _otherWithArticle = {'له', 'ذي', 'ان', 'يا', 'يس'};
final _conjunction = RegExp(r'^[وف]?$');
final _article = RegExp(r'^(?:[وفبك]?ال|[وف]?لل)$');

bool isShortWord(String key) => key.length <= 2;

bool isParticle(String key) =>
    key.length == 1 && particles.contains(key.codeUnits.single);

bool isWholeWord(String word, String key) {
  if (!word.endsWith(key)) return false;
  final before = word.substring(0, word.length - key.length);
  return _conjunction.hasMatch(before) ||
      _article.hasMatch(before) && !_otherWithArticle.contains(key);
}

bool holdsWord(String text, String key) =>
    text.contains(key) &&
    (!isShortWord(key) ||
        text.split(' ').any((word) => isWholeWord(word, key)));
