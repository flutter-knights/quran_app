import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/localization/pending_s.dart';
import '../../domain/entities/hadith.dart';
import '../../domain/entities/hadith_bookmark.dart';
import '../../domain/entities/saved_hadith.dart';
import '../../domain/repositories/hadith_bookmark_repository.dart';
import '../datasources/local/ahadith_local_data_source.dart';
import '../datasources/local/hadith_bookmark_local_data_source.dart';

class HadithBookmarkRepositoryImpl implements HadithBookmarkRepository {
  HadithBookmarkRepositoryImpl({required this.dataSource, required this.texts});
  final HadithBookmarkLocalDataSource dataSource;
  final AhadithLocalDataSource texts;

  @override
  Future<Either<Failure, List<SavedHadith>>> getAll() async {
    await keepLocalTexts();
    return _guard(
      () async => [
        for (final SavedHadith(:bookmark, :hadith) in dataSource.getAll())
          SavedHadith(bookmark: bookmark, hadith: hadith ?? _local(bookmark)),
      ],
    );
  }

  @override
  Future<Either<Failure, Unit>> keepLocalTexts() => _guard(() async {
    for (final SavedHadith(:bookmark, :hadith) in dataSource.getAll()) {
      if (hadith != null) continue;
      final text = texts.storedText(bookmark.bookSlug, bookmark.hadithNumber);
      if (text != null) await dataSource.keepText(bookmark, text);
    }
    return unit;
  });

  Hadith? _local(HadithBookmark bookmark) =>
      texts.text(bookmark.bookSlug, bookmark.hadithNumber);

  @override
  Future<Either<Failure, Unit>> save(
    HadithBookmark bookmark, {
    Hadith? hadith,
    int? at,
  }) => _guard(() async {
    await dataSource.save(bookmark, hadith: hadith ?? _local(bookmark), at: at);
    return unit;
  });

  @override
  Future<Either<Failure, int>> remove(HadithBookmark bookmark) =>
      _guard(() => dataSource.remove(bookmark));

  @override
  Future<Either<Failure, Unit>> keepText(
    HadithBookmark bookmark,
    Hadith hadith,
  ) => _guard(() async {
    await dataSource.keepText(bookmark, hadith);
    return unit;
  });

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (_) {
      return Left(CacheFailure(PendingS.current.failure_cache));
    }
  }
}
