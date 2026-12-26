part of 'search_cubit.dart';

typedef LoneWord = ({String word, int ayat, int adhkar, int hadith});

class SearchState extends Equatable {
  const SearchState({
    this.answer,
    this.slugs = const [],
    this.books = const {},
  });

  final SearchAnswer? answer;
  final List<String> slugs;
  final Map<String, BookAnswer> books;

  SearchState withBooks(Map<String, BookAnswer> books) =>
      SearchState(answer: answer, slugs: slugs, books: books);

  bool get isBlank =>
      answer == null || answer!.place == null && !answer!.searched;

  int get booksDone =>
      books.values.where((book) => book.failure == null).length;

  bool get isCounting => books.length < slugs.length;

  int get hadithTotal => books.values.fold(0, (sum, book) => sum + book.total);

  List<String> get found => [
    for (final slug in slugs)
      if ((books[slug]?.total ?? 0) > 0) slug,
  ];

  List<String> get failed => [
    for (final slug in slugs)
      if (books[slug]?.failure != null) slug,
  ];

  List<(String, HadithEntry)> get reordered => [
    if (!isCounting && hadithTotal == 0)
      for (final slug in slugs)
        for (final entry in books[slug]?.reordered ?? const <HadithEntry>[])
          (slug, entry),
  ];

  int get total => (answer?.isExact ?? false ? answer!.total : 0) + hadithTotal;

  bool get isNothing =>
      answer != null &&
      answer!.searched &&
      answer!.place == null &&
      answer!.total == 0 &&
      !isCounting &&
      failed.isEmpty &&
      hadithTotal == 0 &&
      reordered.isEmpty;

  LoneWord? get loneWord {
    if (isCounting || total > 0) return null;
    LoneWord? rarest;
    for (final MapEntry(key: word, value: count) in answer!.words.entries) {
      final hadith = books.values.fold(
        0,
        (sum, book) => sum + (book.words[word] ?? 0),
      );
      final all = count.ayat + count.adhkar + hadith;
      if (all == 0) continue;
      if (rarest == null || all < rarest.ayat + rarest.adhkar + rarest.hadith) {
        rarest = (
          word: word,
          ayat: count.ayat,
          adhkar: count.adhkar,
          hadith: hadith,
        );
      }
    }
    return rarest;
  }

  @override
  List<Object?> get props => [answer, slugs, books];
}
