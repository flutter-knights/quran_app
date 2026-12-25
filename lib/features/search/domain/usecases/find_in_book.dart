import 'package:quran_app/core/helper%20functions/ahadith_helpers.dart';
import 'package:quran_app/features/ahadith/domain/usecases/search_hadith_book.dart';
import 'package:quran_app/features/search/domain/entities/book_answer.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';

class FindInBook {
  FindInBook(this._search);

  static const _kept = 6 * 7;

  final SearchHadithBook _search;
  final _known = <(String, String), BookAnswer>{};

  Future<BookAnswer> call(String bookSlug, String query) async {
    final key = (bookSlug, query);
    if (_known.remove(key) case final known?) return _known[key] = known;
    final answer = await _find(bookSlug, query);
    if (answer.failure == null) {
      _known[key] = answer;
      if (_known.length > _kept) _known.remove(_known.keys.first);
    }
    return answer;
  }

  Future<BookAnswer> more(
    String bookSlug,
    String query,
    BookAnswer known,
  ) async {
    final next = await _search(
      bookSlug: bookSlug,
      query: query,
      page: known.pages + 1,
    );
    return next.fold(
      (failure) => known.nextPage(failure: failure),
      (found) => _known[(bookSlug, query)] = known.nextPage(found: found),
    );
  }

  Future<BookAnswer> _find(String bookSlug, String query) async {
    final words = wordsOf(asTyped(query));
    final found = await _search(
      bookSlug: bookSlug,
      query: query,
      words: words.every(AhadithHelpers.isArabic) ? words : const [],
    );
    return found.fold(
      (failure) => BookAnswer(failure: failure),
      (found) => BookAnswer(
        total: found.total,
        entries: found.entries,
        hasMore: found.hasMore,
        reordered: found.reordered,
        words: found.words,
      ),
    );
  }

  void dispose() => _search.dispose();
}
