import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/usecases/get_adhkar.dart';
import 'package:quran_app/features/adhkar/domain/usecases/search_adhkar.dart';
import 'package:quran_app/features/ahadith/domain/services/typed_words.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/domain/entities/search_answer.dart';
import 'package:quran_app/features/search/domain/services/ayah_index.dart';
import 'package:quran_app/features/search/domain/services/place_parser.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';
import 'package:quran_app/features/search/domain/services/surah_names.dart';

class FindAnswer {
  FindAnswer({
    required Future<AyahIndex> ayat,
    required GetAdhkar getAdhkar,
    required GetHadithBook getBook,
  }) : _ayat = ayat,
       _getAdhkar = getAdhkar,
       _getBook = getBook;

  final Future<AyahIndex> _ayat;
  final GetAdhkar _getAdhkar;
  final GetHadithBook _getBook;
  SearchAdhkar? _adhkar;
  final _dhikrKeys = <(AdhkarCategoryId, String), String>{};

  Future<SearchAnswer> call(String query, {String? bookSlug}) async {
    final place = _existing(parsePlace(query, bookSlug: bookSlug));
    final typed = asTyped(query);
    if (place != null && !place.named ||
        searchKey(typed).length < 2 ||
        isArticle(typed)) {
      return SearchAnswer(query: query, place: place);
    }
    if (bookSlug != null) return SearchAnswer(query: query, searched: true);
    final index = await _ayat;
    final adhkar = await _readAdhkar();
    final ayat = hasArabic(typed)
        ? index.phrase(typed)
        : const <AyahIdentifier>[];
    final hits = _withPhrase(adhkar, typed);
    if (place != null || ayat.isNotEmpty || hits.isNotEmpty) {
      return SearchAnswer(
        query: query,
        place: place,
        searched: true,
        ayat: ayat,
        adhkar: hits,
        adhkarFailed: adhkar == null,
      );
    }
    final words = wordsOf(typed);
    final otherAyat = index.allOf(words);
    final otherAdhkar = _everyWord(adhkar, words);
    return SearchAnswer(
      query: query,
      searched: true,
      ayat: otherAyat,
      adhkar: otherAdhkar,
      adhkarFailed: adhkar == null,
      reordered: otherAyat.isNotEmpty || otherAdhkar.isNotEmpty,
      words: {
        for (final word in longWords(typed))
          word: (
            ayat: index.phrase(word).length,
            adhkar: _withPhrase(adhkar, word).length,
          ),
      },
      closest: closestSurah(query),
    );
  }

  Place? _existing(Place? place) {
    if (place is! HadithPlace) return place;
    final entry = _getBook(place.bookSlug)?.entryOf(place.number);
    return entry == null ? null : HadithPlace(place.bookSlug, entry.number);
  }

  List<DhikrHit> _withPhrase(SearchAdhkar? adhkar, String query) => [
    for (final hit in adhkar?.call(joinParticles(query)) ?? const <DhikrHit>[])
      if (isShortWord(wordKey(query)) || _holds(hit, query)) hit,
  ];

  List<DhikrHit> _everyWord(SearchAdhkar? adhkar, List<String> words) {
    if (adhkar == null || words.isEmpty) return const [];
    return words
        .map((word) => adhkar(word).where((hit) => _holds(hit, word)).toSet())
        .reduce((all, hits) => all.intersection(hits))
        .toList();
  }

  bool _holds(DhikrHit hit, String word) =>
      !isShortWord(searchKey(word)) || holdsWord(_keyOf(hit), wordKey(word));

  String _keyOf(DhikrHit hit) {
    final (:category, :dhikr) = hit;
    return _dhikrKeys[(category.id, dhikr.id)] ??= wordKey(
      [
        for (final title in [dhikr.title, category.title])
          '${title.ar} ${title.en}',
        dhikr.words,
      ].join(' '),
    );
  }

  Future<SearchAdhkar?> _readAdhkar() async =>
      _adhkar ??= (await _getAdhkar()).fold((_) => null, SearchAdhkar.new);
}
