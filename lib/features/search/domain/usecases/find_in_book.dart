import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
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
    final page = known.pages + 1;
    final found = await _search(bookSlug: bookSlug, query: query, page: page);
    return found.fold(
      (_) => known,
      (matches) => _known[(bookSlug, query)] = BookAnswer(
        total: known.total,
        entries: {...known.entries, ...matches.entries}.toList(),
        hasMore: matches.hasMore,
        pages: page,
      ),
    );
  }

  Future<BookAnswer> _find(String bookSlug, String query) async {
    final found = await _search(bookSlug: bookSlug, query: query);
    return found.fold((failure) async => BookAnswer(failure: failure), (
      matches,
    ) async {
      if (matches.total > 0) {
        return BookAnswer(
          total: matches.total,
          entries: matches.entries,
          hasMore: matches.hasMore,
        );
      }
      final words = {
        for (final word in query.split(RegExp(r'\s+')))
          if (!isShortWord(searchKey(word))) word,
      };
      if (words.length < 2 || !hasArabic(query)) return const BookAnswer();
      final counts = <String, int>{};
      Set<HadithEntry>? common;
      for (final word in words) {
        await Future<void>.delayed(Duration.zero);
        final entries = (await _search(
          bookSlug: bookSlug,
          query: word,
        )).fold((_) => const <HadithEntry>[], (found) => found.entries);
        counts[word] = entries.length;
        common = common?.intersection(entries.toSet()) ?? entries.toSet();
      }
      return BookAnswer(reordered: common!.toList(), words: counts);
    });
  }

  void dispose() => _search.dispose();
}
