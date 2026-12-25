import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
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
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';

const _gradeInTheSource = {
  HadithStatus.sahih: 'Sahih',
  HadithStatus.hasan: 'Hasan',
  HadithStatus.daeef: 'Da`eef',
};

const _latinPunctuation = {'،': ',', '؛': ';', '؟': '?'};

final _arabicPunctuation = RegExp('[${_latinPunctuation.keys.join()}]');
final _aroundWords = RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true);

typedef _Wanted = ({List<String> texts, String key, bool wholeWord});

List<int> _holding(_Wanted wanted) {
  final (:texts, :key, :wholeWord) = wanted;
  final forms = wholeForms(key);
  return [
    for (final (i, text) in texts.indexed)
      if (wholeWord ? forms.any(' $text '.contains) : text.contains(key)) i,
  ];
}

List<int> _holdingInEnglish(_Wanted wanted) => _holding((
  texts: wanted.texts.map(hadithSearchKey).toList(),
  key: wanted.key,
  wholeWord: false,
));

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
    bool wholeWord = false,
  }) async {
    final book = catalog.book(bookSlug);
    final words = query.trim();
    final key = hadithSearchKey(words);
    if (book == null || key.isEmpty) {
      return const Right(HadithMatches(total: 0, entries: []));
    }
    if (AhadithHelpers.isArabic(key)) {
      return _inIndex(book, key, wholeWord, (grade: grade, kitabId: kitabId));
    }
    if (local.isWhole(book)) {
      return Right(
        await _matching(
          book.entriesOf(kitabId: kitabId, grade: grade),
          (entry) => local.text(bookSlug, entry.number)?.englishHadith,
          key,
          _holdingInEnglish,
        ),
      );
    }
    return _atTheSource(book, words, grade, kitabId, page);
  }

  Future<Either<Failure, HadithMatches>> _inIndex(
    HadithBook book,
    String key,
    bool wholeWord,
    ({HadithStatus? grade, int? kitabId}) filter,
  ) async {
    final texts = await index.open(book.slug);
    if (texts == null) {
      return Left(HadithIndexFailure(PendingS.current.failure_unexpected));
    }
    return Right(
      await _matching(
        book.entriesOf(kitabId: filter.kitabId, grade: filter.grade),
        (entry) => texts[entry.number]?.text,
        key,
        _holding,
        wholeWord: wholeWord,
      ),
    );
  }

  Future<HadithMatches> _matching(
    List<HadithEntry> entries,
    String? Function(HadithEntry) textOf,
    String key,
    List<int> Function(_Wanted) search, {
    bool wholeWord = false,
  }) async {
    final found = await compute(search, (
      texts: [for (final entry in entries) textOf(entry) ?? ''],
      key: key,
      wholeWord: wholeWord,
    ));
    return HadithMatches(
      total: found.length,
      entries: [for (final i in found) entries[i]],
    );
  }

  Future<Either<Failure, HadithMatches>> _atTheSource(
    HadithBook book,
    String words,
    HadithStatus? grade,
    int? kitabId,
    int page,
  ) async {
    final deletions = local.deletionsOf(book.slug);
    try {
      final found = await remote.searchEnglish(
        words
            .replaceAllMapped(
              _arabicPunctuation,
              (mark) => _latinPunctuation[mark[0]]!,
            )
            .replaceAll(_aroundWords, ''),
        book.slug,
        status: _gradeInTheSource[grade],
        chapterNumber: book.kitab(kitabId)?.number,
        page: page,
      );
      await local.cacheTexts(
        book.slug,
        found.ahadithList,
        deletions: deletions,
      );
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

  @override
  void dispose() => index.close();
}
