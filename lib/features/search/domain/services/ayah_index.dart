import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';
import 'package:quran_app/features/ahadith/domain/services/typed_words.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';

final _letter = RegExp('[\u0621-\u064A\u0671]');
final _spaces = RegExp(r'\s+');
final _soft = softAlef.codeUnitAt(0);
final _space = ' '.codeUnitAt(0);
final _alef = 'ا'.codeUnitAt(0);

List<String> ayahWords(AyahIdentifier ayah) {
  final words = <String>[];
  for (final part in verseWithoutBasmala(
    ayah.surah,
    ayah.ayah,
  ).split(_spaces)) {
    words.isEmpty || _letter.hasMatch(part)
        ? words.add(part)
        : words.last = '${words.last}\u00A0$part';
  }
  return words;
}

typedef AyahKeys = ({Uint16List text, Uint32List starts});

AyahKeys readAyahKeys() {
  final text = StringBuffer();
  final starts = [0];
  for (final (:surah, :ayah) in _places) {
    text.write(' ${textKey(verseWithoutBasmala(surah, ayah))} ');
    starts.add(text.length);
  }
  return (
    text: Uint16List.fromList('$text'.codeUnits),
    starts: Uint32List.fromList(starts),
  );
}

Iterable<({int surah, int ayah})> get _places => [
  for (var surah = 1; surah <= quran.totalSurahCount; surah++)
    for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++)
      (surah: surah, ayah: ayah),
];

class AyahIndex {
  AyahIndex(AyahKeys keys) : _text = keys.text, _starts = keys.starts;

  static final _ayat = [
    for (final (:surah, :ayah) in _places)
      AyahIdentifier(surah: surah, ayah: ayah),
  ];
  static final _all = List.generate(_ayat.length, (at) => at);

  final Uint16List _text;
  final Uint32List _starts;

  List<AyahIdentifier> phrase(String query) =>
      _inOrder(_withAny(keyForms(query), _all));

  List<AyahIdentifier> allOf(List<String> words) {
    if (words.isEmpty) return const [];
    var common = _all;
    for (final word in words.sortedBy((word) => -word.length)) {
      common = _withWord(word, common);
    }
    return _inOrder(common);
  }

  List<AyahIdentifier> _inOrder(List<int> found) => [
    for (final at in found..sort()) _ayat[at],
  ];

  List<int> _withWord(String word, List<int> ayat) {
    final key = wordKey(word);
    return isShortWord(key)
        ? _with(
            '${textKey(word)} ',
            ayat,
            (at) => isWholeWord(_wordAt(at), key),
          )
        : _withAny(keyForms(word), ayat);
  }

  String _wordAt(int at) => String.fromCharCodes(
    _text,
    _text.lastIndexOf(_space, at) + 1,
    _text.indexOf(_space, at + 1),
  ).replaceAll(softAlef, 'ا');

  List<int> _withAny(Set<String> keys, List<int> ayat) =>
      {for (final key in keys) ..._with(key, ayat)}.toList();

  List<int> _with(
    String key,
    List<int> ayat, [
    bool Function(int at)? isRight,
  ]) {
    if (key.isEmpty) return const [];
    final wanted = Uint16List.fromList(key.codeUnits);
    final first = wanted.first;
    final found = <int>[];
    for (final ayah in ayat) {
      final end = _starts[ayah + 1];
      for (var at = _starts[ayah]; at <= end - wanted.length; at++) {
        if (_text[at] != first) continue;
        var same = 1;
        for (var to = at + 1; same < wanted.length && to < end; to++) {
          final letter = _text[to];
          if (letter == wanted[same] ||
              letter == _soft && wanted[same] == _alef) {
            same++;
          } else if (letter != _soft) {
            break;
          }
        }
        if (same < wanted.length || !(isRight?.call(at) ?? true)) continue;
        found.add(ayah);
        break;
      }
    }
    return found;
  }
}
