import 'package:quran_app/features/ahadith/domain/services/typed_words.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';

final _word = RegExp('[^ ]+');

class KeyedWords {
  KeyedWords(this.words) {
    final text = StringBuffer(' ');
    final keyed = [
      for (final (i, word) in words.indexed)
        if (textKey(word) case final key when key.isNotEmpty) (i, key),
    ];
    for (final (at, (i, key)) in keyed.indexed) {
      final (_, next) = keyed.elementAtOrNull(at + 1) ?? (i, '');
      final written = isParticle(key) && next.length > 1 ? key : '$key ';
      text.write(written);
      _owners.addAll(List.filled(written.length, i));
    }
    _text = '$text';
  }

  final List<String> words;
  final _owners = <int>[0];
  late final String _text;
  late final _written = [
    for (final match in _word.allMatches(_text))
      (
        written: match[0]!.replaceAll(softAlef, 'ا'),
        shown: _owners[match.end - 1],
      ),
  ];

  Set<int> matched(String query) {
    final typed = asTyped(query);
    if (searchKey(typed).isEmpty) return const {};
    final phrase = _owned(typed);
    if (phrase.isNotEmpty) return phrase;
    final words = wordsOf(typed);
    final places = words.map(_placesOf).toList();
    return places.length == 1 ? places.single : _closest(places);
  }

  Set<int> _owned(String query) => [
    for (final inside in [false, true])
      for (final key in keyForms(query)) _pattern(key, inside: inside),
  ].map(_ownedBy).firstWhere((found) => found.isNotEmpty, orElse: () => {});

  Set<int> _ownedBy(RegExp pattern) => {
    for (final match in pattern.allMatches(_text))
      ..._owners.sublist(
        match[0]!.startsWith(' ') ? match.start + 1 : match.start,
        match.end,
      ),
  };

  Set<int> _placesOf(String word) {
    final key = wordKey(word);
    if (!isShortWord(key)) return _owned(word);
    return {
      for (final (:written, :shown) in _written)
        if (isWholeWord(written, key)) shown,
    };
  }

  RegExp _pattern(String key, {required bool inside}) => RegExp(
    [
      for (final (i, letter) in key.split('').indexed)
        letter == 'ا' && (i > 0 || inside)
            ? '[ا$softAlef]'
            : i == 0
            ? letter
            : '$softAlef*$letter',
    ].join(),
  );

  Set<int> _closest(List<Set<int>> places) {
    if (places.any((p) => p.isEmpty)) return const {};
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
