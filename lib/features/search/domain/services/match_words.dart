import 'package:quran_app/features/search/domain/services/search_key.dart';

class KeyedWords {
  KeyedWords(this.words) {
    final text = StringBuffer(' ');
    for (final (i, word) in words.indexed) {
      final key = searchKey(word);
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
    final phrase = _owned(key);
    return phrase.isNotEmpty ? phrase : _closest(key.split(' '));
  }

  Set<int> _owned(String key, {bool whole = false}) {
    final pattern = whole ? ' $key ' : key;
    final found = <int>{};
    for (
      var at = _text.indexOf(pattern);
      at >= 0;
      at = _text.indexOf(pattern, at + key.length)
    ) {
      final start = whole ? at + 1 : at;
      found.addAll(_owners.sublist(start, start + key.length));
    }
    return found;
  }

  Set<int> _closest(List<String> parts) {
    final places = [
      for (final part in parts) _owned(part, whole: isShortWord(part)).toList(),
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
