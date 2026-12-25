import 'package:quran_app/features/adhkar/domain/usecases/get_adhkar.dart';
import 'package:quran_app/features/adhkar/domain/usecases/search_adhkar.dart';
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

  Future<SearchAnswer> call(String query, {String? bookSlug}) async {
    final place = _existing(parsePlace(query, bookSlug: bookSlug));
    final key = searchKey(query);
    if (place != null && !place.named || key.length < 2 || isArticle(query)) {
      return SearchAnswer(query: query, place: place);
    }
    if (bookSlug != null) return SearchAnswer(query: query, searched: true);
    final index = await _ayat;
    final adhkar = await _readAdhkar();
    final ayat = hasArabic(query)
        ? index.phrase(key)
        : const <AyahIdentifier>[];
    final hits = adhkar?.call(query) ?? const [];
    final parts = {...key.split(' ')}.toList();
    if (place != null ||
        ayat.isNotEmpty ||
        hits.isNotEmpty ||
        parts.length < 2) {
      return SearchAnswer(
        query: query,
        place: place,
        searched: true,
        ayat: ayat,
        adhkar: hits,
        adhkarFailed: adhkar == null,
        closest: ayat.isEmpty && hits.isEmpty && place == null
            ? closestSurah(query)
            : null,
      );
    }
    final otherAyat = index.allOf(parts);
    final otherAdhkar = _everyWord(adhkar, parts);
    return SearchAnswer(
      query: query,
      searched: true,
      ayat: otherAyat,
      adhkar: otherAdhkar,
      adhkarFailed: adhkar == null,
      reordered: otherAyat.isNotEmpty || otherAdhkar.isNotEmpty,
      words: {
        for (final word in query.split(RegExp(r'\s+')))
          if (!isShortWord(searchKey(word)))
            word: (
              ayat: index.phrase(searchKey(word)).length,
              adhkar: adhkar?.call(word).length ?? 0,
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

  List<DhikrHit> _everyWord(SearchAdhkar? adhkar, List<String> parts) {
    if (adhkar == null) return const [];
    final words = parts.where((word) => !isShortWord(word));
    if (words.length < 2) return const [];
    return words
        .map((word) => adhkar(word).toSet())
        .reduce((all, hits) => all.intersection(hits))
        .toList();
  }

  Future<SearchAdhkar?> _readAdhkar() async =>
      _adhkar ??= (await _getAdhkar()).fold((_) => null, SearchAdhkar.new);
}
