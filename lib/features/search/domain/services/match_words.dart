import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';

class KeyedWords {
  KeyedWords(this.words) {
    final text = StringBuffer(' ');
    for (final (i, word) in words.indexed) {
      final key = textKey(word);
      if (key.isEmpty) continue;
      text.write('$key ');
      _owners.addAll(List.filled(key.length + 1, i));
    }
    _text = '$text';
  }

  final List<String> words;
  final _owners = <int>[0];
  late final String _text;

  Set<int> matched(String query) {
    final key = searchKey(query);
    if (key.isEmpty) return const {};
    final phrase = _owned(query);
    return phrase.isNotEmpty ? phrase : _closest(wordsOf(query));
  }

  Set<int> _owned(String query) => keyForms(
    query,
  ).map(_ownedBy).firstWhere((found) => found.isNotEmpty, orElse: () => {});

  Set<int> _ownedBy(String key) => {
    for (final match in _pattern(key).allMatches(_text))
      ..._owners.sublist(
        key.startsWith(' ') ? match.start + 1 : match.start,
        match.end,
      ),
  };

  Set<int> _placesOf(String word) {
    if (!isShortWord(searchKey(word))) return _owned(word);
    final whole = {
      for (final form in wholeForms(textKey(word))) ..._ownedBy(form),
    };
    return whole.isEmpty ? _owned(word) : whole;
  }

  RegExp _pattern(String key) => RegExp(
    [
      for (final (i, letter) in key.split('').indexed)
        i == 0
            ? letter
            : letter == 'ا'
            ? '[ا$softAlef]'
            : '$softAlef*$letter',
    ].join(),
  );

  Set<int> _closest(List<String> words) {
    final places = [for (final word in words) _placesOf(word).toList()];
    if (words.length < 2 || places.any((p) => p.isEmpty)) return const {};
    Set<int>? best;
    for (final start in {for (final place in places) ...place}) {
      final chosen = <int>{};
      for (final place in places) {
        final next = place.where((i) => i >= start).firstOrNull;
        if (next == null) break;
        chosen.add(next);
      }
      if (chosen.isEmpty) continue;
      if (places.any((p) => !p.any(chosen.contains))) continue;
      if (best == null || _span(chosen) < _span(best)) best = chosen;
    }
    return best ?? const {};
  }

  int _span(Set<int> at) =>
      at.reduce((a, b) => a > b ? a : b) - at.reduce((a, b) => a < b ? a : b);
}
