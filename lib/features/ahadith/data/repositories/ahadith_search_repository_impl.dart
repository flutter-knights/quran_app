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
import 'package:quran_app/features/ahadith/domain/services/typed_words.dart';

const _gradeInTheSource = {
  HadithStatus.sahih: 'Sahih',
  HadithStatus.hasan: 'Hasan',
  HadithStatus.daeef: 'Da`eef',
};

const _latinPunctuation = {'،': ',', '؛': ';', '؟': '?'};

final _arabicPunctuation = RegExp('[${_latinPunctuation.keys.join()}]');
final _aroundWords = RegExp(
  r'^(?:ﷺ|[^\p{L}\p{N}])+|(?:ﷺ|[^\p{L}\p{N}])+$',
  unicode: true,
);

typedef _Wanted = ({List<String> texts, String key, List<String> words});
typedef _Found = ({List<int> phrase, List<int> reordered, List<int> counts});

_Found _find(_Wanted wanted) {
  final (:texts, :key, :words) = wanted;
  final phrase = [
    for (final (i, text) in texts.indexed)
      if (text.contains(key)) i,
  ];
  if (phrase.isNotEmpty || words.isEmpty) {
    return (phrase: phrase, reordered: const [], counts: const []);
  }
  return (
    phrase: phrase,
    reordered: [
      for (final (i, text) in texts.indexed)
        if (words.every((word) => holdsWord(text, word))) i,
    ],
    counts: [
      for (final word in words)
        texts.where((text) => text.contains(word)).length,
    ],
  );
}

_Found _findInEnglish(_Wanted wanted) => _find((
  texts: wanted.texts.map(hadithSearchKey).toList(),
  key: wanted.key,
  words: const [],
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
    List<String> words = const [],
  }) async {
    final book = catalog.book(bookSlug);
    final typed = query.trim();
    final key = hadithSearchKey(typed);
    if (book == null || key.isEmpty) {
      return const Right(HadithMatches(total: 0, entries: []));
    }
    final own = hadithSearchKey(typed.replaceAll('ﷺ', ' '));
    if (own.isEmpty || AhadithHelpers.isArabic(own)) {
      return _inIndex(book, key, words, (grade: grade, kitabId: kitabId));
    }
    if (local.isWhole(book)) {
      return Right(
        await _matching(
          book.entriesOf(kitabId: kitabId, grade: grade),
          (entry) => local.text(bookSlug, entry.number)?.englishHadith,
          key,
          _findInEnglish,
        ),
      );
    }
    return _atTheSource(book, typed, grade, kitabId, page);
  }

  Future<Either<Failure, HadithMatches>> _inIndex(
    HadithBook book,
    String key,
    List<String> words,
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
        _find,
        words: words,
      ),
    );
  }

  Future<HadithMatches> _matching(
    List<HadithEntry> entries,
    String? Function(HadithEntry) textOf,
    String key,
    _Found Function(_Wanted) search, {
    List<String> words = const [],
  }) async {
    final keys = words.map(hadithSearchKey).toList();
    final (:phrase, :reordered, :counts) = await compute(search, (
      texts: [for (final entry in entries) textOf(entry) ?? ''],
      key: key,
      words: keys,
    ));
    return HadithMatches(
      total: phrase.length,
      entries: [for (final i in phrase) entries[i]],
      reordered: [for (final i in reordered) entries[i]],
      words: {
        for (final (i, count) in counts.indexed)
          if (!isShortWord(keys[i])) words[i]: count,
      },
    );
  }

  Future<Either<Failure, HadithMatches>> _atTheSource(
    HadithBook book,
    String typed,
    HadithStatus? grade,
    int? kitabId,
    int page,
  ) async {
    final deletions = local.deletionsOf(book.slug);
    try {
      final found = await remote.searchEnglish(
        typed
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
