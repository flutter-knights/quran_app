import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/repositories/adhkar_repository.dart';
import 'package:quran_app/features/adhkar/domain/usecases/get_adhkar.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_matches.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_search_repository.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/search_hadith_book.dart';
import 'package:quran_app/features/search/domain/services/ayah_index.dart';
import 'package:quran_app/features/search/domain/usecases/find_answer.dart';
import 'package:quran_app/features/search/domain/usecases/find_in_book.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';

import '../adhkar/adhkar_fixture.dart';
import '../ahadith/hadith_fixture.dart';

final ayahIndex = AyahIndex(readAyahKeys());

class FakeAdhkarRepository implements AdhkarRepository {
  Failure? failure;

  @override
  Future<Either<Failure, List<AdhkarCategory>>> getAdhkar() async =>
      failure == null ? Right(allAdhkar) : Left(failure!);
}

class FakeHadithSearch implements AhadithSearchRepository {
  final matches = <String, Map<String, List<String>>>{};
  final failures = <String, Failure>{};
  final failingPages = <String, Failure>{};
  final totals = <String, int>{};
  final asked = <String>[];
  final gates = <String, Completer<void>>{};
  var disposed = 0;

  void has(String query, Map<String, List<String>> books) =>
      matches[query] = books;

  @override
  Future<Either<Failure, HadithMatches>> searchBook({
    required String bookSlug,
    required String query,
    HadithStatus? grade,
    int? kitabId,
    int page = 1,
    List<String> words = const [],
  }) async {
    asked.add('$bookSlug $query${page == 1 ? '' : ' $page'}');
    await gates[bookSlug]?.future;
    if (failures[bookSlug] case final failure?) return Left(failure);
    if (failingPages[bookSlug] case final failure? when page > 1) {
      return Left(failure);
    }
    final book = bookOf(bookSlug);
    final all = [
      for (final number in matches[query]?[bookSlug] ?? const <String>[])
        book.entryOf(number)!,
    ];
    final total = totals[bookSlug];
    if (total == null) {
      final each = {
        if (all.isEmpty)
          for (final word in words)
            word: {
              for (final number in matches[word]?[bookSlug] ?? const <String>[])
                book.entryOf(number)!,
            },
      };
      return Right(
        HadithMatches(
          total: all.length,
          entries: all,
          reordered: each.isEmpty
              ? const []
              : each.values.reduce((a, b) => a.intersection(b)).toList(),
          words: {
            for (final MapEntry(:key, :value) in each.entries)
              if (key.length > 2) key: value.length,
          },
        ),
      );
    }
    const size = 3;
    final shown = all.skip((page - 1) * size).take(size).toList();
    return Right(
      HadithMatches(
        total: total,
        entries: shown,
        hasMore: page * size < all.length,
      ),
    );
  }

  @override
  void dispose() => disposed++;
}

class SearchWorld {
  final adhkar = FakeAdhkarRepository();
  final hadith = FakeHadithSearch();

  late final findAnswer = FindAnswer(
    ayat: Future.value(ayahIndex),
    getAdhkar: GetAdhkar(adhkar),
    getBook: GetHadithBook(hadithCatalog),
  );
  late final findInBook = FindInBook(SearchHadithBook(hadith));

  SearchCubit cubit() => SearchCubit(findAnswer, findInBook);
}

final bukhariFive = [
  for (final entry in bookOf('sahih-bukhari').entries.take(5)) entry.number,
];

HadithEntry entryOf(String slug, String number) =>
    bookOf(slug).entryOf(number)!;

String firstOf(String slug) => bookOf(slug).entries.first.number;
