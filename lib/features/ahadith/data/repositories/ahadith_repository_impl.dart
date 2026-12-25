import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:quran_app/core/constants/hadith_constants.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/remote/ahadith_remote_data_source.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_failures.dart';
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
  static const _noSpaceLeft = 28;

  final _pagesOnTheWay = <String, Future<void>>{};
  final _deletions = <String, int>{};

  @override
  bool hasTexts(String bookSlug) => local.textsOf(bookSlug) > 0;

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
    try {
      for (final page in {
        for (final e in _missing(bookSlug, entries)) e.page,
      }) {
        await _fetchPage(bookSlug, page);
      }
      for (final entry in _missing(bookSlug, entries)) {
        await _fetchHadith(bookSlug, entry.number);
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
        await _fetchHadith(bookSlug, number);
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
    final pages = _pagesOf(bookSlug);
    for (var page = 1; page <= pages; page++) {
      final failure = await _fetchPatiently(bookSlug, page);
      if (failure != null) {
        yield Left(failure);
        return;
      }
      yield Right(
        DownloadProgress(bookSlug: bookSlug, progress: page * 100 ~/ pages),
      );
    }
  }

  @override
  Future<Either<Failure, List<HadithBookSpace>>> booksSpace() async {
    try {
      return Right([
        for (final HadithBook(:slug) in catalog.books)
          if (hasTexts(slug))
            HadithBookSpace(
              bookSlug: slug,
              bytes: await local.bytesOf(slug),
              texts: local.textsOf(slug),
              complete: local.pagesOf(slug) >= _pagesOf(slug),
            ),
      ]);
    } catch (e) {
      return Left(_failureOf(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteBook(String bookSlug) {
    _forget(bookSlug);
    return _delete(() => local.deleteBook(bookSlug));
  }

  @override
  Future<Either<Failure, Unit>> deleteAllBooks() {
    for (final book in catalog.books) {
      _forget(book.slug);
    }
    return _delete(local.deleteAll);
  }

  @override
  Future<bool> isSourceReachable() => remote.isReachable();

  void _forget(String bookSlug) =>
      _deletions.update(bookSlug, (count) => count + 1, ifAbsent: () => 1);

  Future<Either<Failure, Unit>> _delete(Future<void> Function() write) async {
    try {
      await write();
      return const Right(unit);
    } catch (_) {
      return Left(CacheFailure(PendingS.current.failure_cache));
    }
  }

  int _pagesOf(String bookSlug) =>
      ((catalog.book(bookSlug)?.count ?? 0) / kPageLimit).ceil();

  List<HadithEntry> _missing(String bookSlug, List<HadithEntry> entries) => [
    for (final entry in entries)
      if (local.text(bookSlug, entry.number) == null) entry,
  ];

  Future<Failure?> _fetchPatiently(String bookSlug, int page) async {
    for (var tries = 1; ; tries++) {
      try {
        await _fetchPage(bookSlug, page);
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

  Future<void> _fetchPage(String bookSlug, int page) {
    if (local.hasPage(bookSlug, page)) return Future.value();
    return _pagesOnTheWay['$bookSlug $page'] ??= () async {
      final deletions = _deletions[bookSlug];
      try {
        final texts = await remote.getAhadithPage(page, bookSlug);
        if (_deletions[bookSlug] != deletions) return;
        await local.cachePage(texts, page, bookSlug);
      } on DioException catch (e) {
        if (e.response?.statusCode != 404) rethrow;
      } finally {
        _pagesOnTheWay.remove('$bookSlug $page');
      }
    }();
  }

  Future<void> _fetchHadith(String bookSlug, String number) async {
    final text = await remote.getHadith(number, bookSlug);
    if (text != null) await local.cacheTexts(bookSlug, [text]);
  }

  Hadith _withChapter(Hadith hadith, String bookSlug) => hadith.copyWith(
    chapter: catalog.book(bookSlug)?.kitab(hadith.chapterId)?.chapter,
  );

  Failure _failureOf(Object error) => switch (error) {
    FileSystemException(osError: OSError(errorCode: _noSpaceLeft)) =>
      StorageFullFailure(PendingS.current.hadith_noSpace),
    _ => Failure.fromException(error),
  };
}
