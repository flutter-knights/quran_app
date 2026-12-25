import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/helper%20functions/ahadith_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/remote/ahadith_remote_data_source.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_failures.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_matches.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_search_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_catalog_repository.dart';

const _gradeInTheSource = {
  HadithStatus.sahih: 'Sahih',
  HadithStatus.hasan: 'Hasan',
  HadithStatus.daeef: 'Da`eef',
};

class AhadithSearchRepositoryImpl implements AhadithSearchRepository {
  AhadithSearchRepositoryImpl({
    required this.index,
    required this.local,
    required this.remote,
    required this.catalog,
  });

  final AhadithArabicSearchLocalDataSource index;
  final AhadithLocalDataSource local;
  final AhadithRemoteDataSource remote;
  final HadithCatalogRepository catalog;

  @override
  Future<Either<Failure, HadithMatches>> searchBook({
    required String bookSlug,
    required String query,
    HadithStatus? grade,
    int? kitabId,
    int page = 1,
  }) async {
    final book = catalog.book(bookSlug);
    final words = query.trim();
    if (book == null || words.isEmpty) {
      return const Right(HadithMatches(total: 0, entries: []));
    }
    if (AhadithHelpers.isArabic(words)) {
      return _inIndex(book, AhadithHelpers.cleanArabicQuery(words), (
        grade: grade,
        kitabId: kitabId,
      ));
    }
    if (local.textsOf(bookSlug) >= book.count) {
      return Right(_inTexts(book, words.toLowerCase(), grade, kitabId));
    }
    return _atTheSource(book, words, grade, kitabId, page);
  }

  Future<Either<Failure, HadithMatches>> _inIndex(
    HadithBook book,
    String words,
    ({HadithStatus? grade, int? kitabId}) filter,
  ) async {
    if (words.isEmpty) return const Right(HadithMatches(total: 0, entries: []));
    final texts = await index.open(book.slug);
    if (texts == null) {
      return Left(HadithIndexFailure(PendingS.current.failure_unexpected));
    }
    return Right(
      _all([
        for (final entry in book.entriesOf(
          kitabId: filter.kitabId,
          grade: filter.grade,
        ))
          if (texts[entry.number]?.text.contains(words) ?? false) entry,
      ]),
    );
  }

  HadithMatches _inTexts(
    HadithBook book,
    String words,
    HadithStatus? grade,
    int? kitabId,
  ) => _all([
    for (final entry in book.entriesOf(kitabId: kitabId, grade: grade))
      if (local
              .text(book.slug, entry.number)
              ?.englishHadith
              .toLowerCase()
              .contains(words) ??
          false)
        entry,
  ]);

  Future<Either<Failure, HadithMatches>> _atTheSource(
    HadithBook book,
    String words,
    HadithStatus? grade,
    int? kitabId,
    int page,
  ) async {
    try {
      final found = await remote.searchEnglish(
        words,
        book.slug,
        status: _gradeInTheSource[grade],
        chapterNumber: book.kitab(kitabId)?.number,
        page: page,
      );
      await local.cacheTexts(book.slug, found.ahadithList);
      return Right(
        HadithMatches(
          total: found.total,
          hasMore: !found.lastPage,
          entries: [
            for (final hadith in found.ahadithList)
              ?book.entryOf(hadith.hadithNumber),
          ],
        ),
      );
    } catch (e) {
      return Left(Failure.fromException(e));
    }
  }

  HadithMatches _all(List<HadithEntry> entries) =>
      HadithMatches(total: entries.length, entries: entries);

  @override
  void dispose() => index.close();
}
