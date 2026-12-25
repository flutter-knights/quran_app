import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/remote/ahadith_remote_data_source.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_catalog_repository.dart';

class AhadithRepositoryImpl implements AhadithRepository {
  AhadithRepositoryImpl({
    required this.local,
    required this.remote,
    required this.catalog,
    this.retryDelay = const Duration(milliseconds: 500),
  });

  final AhadithLocalDataSource local;
  final AhadithRemoteDataSource remote;
  final HadithCatalogRepository catalog;
  final Duration retryDelay;

  static const _triesPerPage = 3;

  final _pagesOnTheWay = <String, Future<void>>{};

  @override
  bool hasTexts(String bookSlug) => local.textsOf(bookSlug) > 0;

  @override
  bool hasWholeBook(String bookSlug) => switch (catalog.book(bookSlug)) {
    final book? => local.isWhole(book),
    null => false,
  };

  @override
  Map<String, Hadith> localTexts(String bookSlug, Iterable<String> numbers) => {
    for (final number in numbers)
      if (local.text(bookSlug, number) case final text?)
        number: _withChapter(text, bookSlug),
  };

  @override
  Future<Either<Failure, Map<String, Hadith>>> getTexts(
    String bookSlug,
    List<HadithEntry> entries,
  ) async {
    final deletions = local.deletionsOf(bookSlug);
    try {
      final book = catalog.book(bookSlug)!;
      for (final page in {
        for (final e in _missing(bookSlug, entries)) e.page,
      }) {
        try {
          await _fetchPage(book, page, deletions);
        } on FileSystemException catch (_) {}
      }
      for (final entry in _missing(bookSlug, entries)) {
        try {
          await _fetchHadith(bookSlug, entry.number, deletions);
        } catch (_) {
          if (!local.hasPage(book, entry.page)) rethrow;
        }
      }
      return Right(localTexts(bookSlug, entries.map((e) => e.number)));
    } catch (e) {
      return Left(_failureOf(e));
    }
  }

  @override
  Future<Either<Failure, Hadith?>> getHadithByNumber({
    required String bookSlug,
    required String hadithNumber,
  }) async {
    final number =
        catalog.book(bookSlug)?.entryOf(hadithNumber)?.number ?? hadithNumber;
    try {
      if (local.text(bookSlug, number) == null) {
        await _fetchHadith(bookSlug, number, local.deletionsOf(bookSlug));
      }
      final text = local.text(bookSlug, number);
      return Right(text == null ? null : _withChapter(text, bookSlug));
    } catch (e) {
      return Left(_failureOf(e));
    }
  }

  @override
  Stream<Either<Failure, DownloadProgress>> downloadBook(
    String bookSlug,
  ) async* {
    final book = catalog.book(bookSlug)!;
    final deletions = local.deletionsOf(bookSlug);
    for (var page = 1; page <= book.pages; page++) {
      final failure = await _fetchPatiently(book, page, deletions);
      if (failure != null) {
        yield Left(failure);
        return;
      }
      yield Right(
        DownloadProgress(
          bookSlug: bookSlug,
          progress: page * 100 ~/ book.pages,
        ),
      );
    }
    if (!local.isWhole(book)) {
      yield Left(UnknownFailure(PendingS.current.failure_unexpected));
    }
  }

  @override
  Future<Either<Failure, List<HadithBookSpace>>> booksSpace() async {
    try {
      return Right([
        for (final book in catalog.books)
          if (hasTexts(book.slug))
            HadithBookSpace(
              bookSlug: book.slug,
              bytes: await local.bytesOf(book.slug),
              texts: local.textsOf(book.slug),
              complete: local.isWhole(book),
            ),
      ]);
    } catch (e) {
      return Left(_failureOf(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteBook(String bookSlug) =>
      _delete(() => local.deleteBook(bookSlug));

  @override
  Future<Either<Failure, Unit>> deleteAllBooks() => _delete(local.deleteAll);

  @override
  Future<bool> isSourceReachable() => remote.isReachable();

  Future<Either<Failure, Unit>> _delete(Future<void> Function() write) async {
    try {
      await write();
      return const Right(unit);
    } catch (_) {
      return Left(CacheFailure(PendingS.current.failure_cache));
    }
  }

  List<HadithEntry> _missing(String bookSlug, List<HadithEntry> entries) => [
    for (final entry in entries)
      if (local.text(bookSlug, entry.number) == null) entry,
  ];

  Future<Failure?> _fetchPatiently(
    HadithBook book,
    int page,
    int deletions,
  ) async {
    for (var tries = 1; ; tries++) {
      try {
        await _fetchPage(book, page, deletions);
        return null;
      } catch (e) {
        final failure = _failureOf(e);
        if (tries == _triesPerPage || failure is StorageFullFailure) {
          return failure;
        }
        await Future<void>.delayed(retryDelay);
      }
    }
  }

  Future<void> _fetchPage(HadithBook book, int page, int deletions) {
    if (local.hasPage(book, page)) return Future.value();
    final key = '${book.slug} $page $deletions';
    return _pagesOnTheWay[key] ??= () async {
      try {
        final texts = await remote.getAhadithPage(page, book.slug);
        await local.cachePage(texts, page, book, deletions: deletions);
      } on DioException catch (e) {
        if (e.response?.statusCode != 404) rethrow;
      } finally {
        _pagesOnTheWay.remove(key);
      }
    }();
  }

  Future<void> _fetchHadith(
    String bookSlug,
    String number,
    int deletions,
  ) async {
    final text = await remote.getHadith(number, bookSlug);
    if (text == null) return;
    await local.cacheTexts(bookSlug, [text], deletions: deletions);
  }

  Hadith _withChapter(Hadith hadith, String bookSlug) => hadith.copyWith(
    chapter: catalog.book(bookSlug)?.kitab(hadith.chapterId)?.chapter,
  );

  Failure _failureOf(Object error) => switch (error) {
    FileSystemException(
      osError: OSError(errorCode: AhadithLocalDataSource.noSpaceLeft),
    ) =>
      StorageFullFailure(PendingS.current.hadith_noSpace),
    _ => Failure.fromException(error),
  };
}
