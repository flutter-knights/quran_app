import 'dart:typed_data';

import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';

final _letter = RegExp('[\u0621-\u064A\u0671]');
final _spaces = RegExp(r'\s+');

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
    text.write(' ${searchKey(verseWithoutBasmala(surah, ayah))} ');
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

  final Uint16List _text;
  final Uint32List _starts;

  List<AyahIdentifier> phrase(String key) => [
    for (final at in _with(key)) _ayat[at],
  ];

  List<AyahIdentifier> allOf(List<String> words) {
    if (words.isEmpty) return const [];
    var common = _withWord(words.first);
    for (final word in words.skip(1)) {
      if (common.isEmpty) return const [];
      common = common.intersection(_withWord(word));
    }
    return [for (final at in common) _ayat[at]];
  }

  Set<int> _withWord(String word) =>
      _with(isShortWord(word) ? ' $word ' : word).toSet();

  List<int> _with(String key) {
    if (key.isEmpty) return const [];
    final wanted = Uint16List.fromList(key.codeUnits);
    final first = wanted.first;
    final found = <int>[];
    for (var ayah = 0; ayah < _ayat.length; ayah++) {
      final last = _starts[ayah + 1] - wanted.length;
      for (var at = _starts[ayah]; at <= last; at++) {
        if (_text[at] != first) continue;
        var same = 1;
        while (same < wanted.length && _text[at + same] == wanted[same]) {
          same++;
        }
        if (same < wanted.length) continue;
        found.add(ayah);
        break;
      }
    }
    return found;
  }
}
