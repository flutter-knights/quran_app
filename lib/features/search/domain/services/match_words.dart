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
    return phrase.isNotEmpty ? phrase : _closest(key.split(' '));
  }

  Set<int> _owned(String query) => keyForms(
    query,
  ).map(_ownedBy).firstWhere((found) => found.isNotEmpty, orElse: () => {});

  Set<int> _ownedBy(String key, {bool whole = false}) => {
    for (final match in _pattern(key, whole).allMatches(_text))
      ..._owners.sublist(
        key.startsWith(' ') ? match.start + 1 : match.start,
        match.end,
      ),
  };

  RegExp _pattern(String key, bool whole) => RegExp(
    [
      for (final (i, letter) in key.split('').indexed)
        i == 0
            ? letter
            : letter == 'ا'
            ? '[ا$softAlef]'
            : '$softAlef*$letter',
      if (whole) '(?=$softAlef* )',
    ].join(),
  );

  Set<int> _closest(List<String> parts) {
    final places = [
      for (final part in parts)
        (isShortWord(part) ? _ownedBy(' $part', whole: true) : _owned(part))
            .toList(),
    ];
    if (parts.length < 2 || places.any((p) => p.isEmpty)) return const {};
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
