import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/daily_hadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/daily_hadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_catalog_repository.dart';
import 'package:quran_app/features/ahadith/domain/usecases/daily_hadith_selector.dart';

class DailyHadithRepositoryImpl implements DailyHadithRepository {
  DailyHadithRepositoryImpl({
    required this.local,
    required this.ahadith,
    required this.catalog,
  });

  final DailyHadithLocalDataSource local;
  final AhadithRepository ahadith;
  final HadithCatalogRepository catalog;

  static const _maxAttempts = 5;

  @override
  Future<Either<Failure, ({Hadith hadith, String bookSlug})>> getDailyHadith(
    DateTime date,
  ) async {
    final key = DailyHadithSelector.dateKey(date);
    try {
      final cached = local.get(key);
      if (cached != null) return Right(_dressed(cached));
      for (var attempt = 0; attempt < _maxAttempts; attempt++) {
        final DailyHadithSelection(:bookSlug, :hadithNumber) =
            DailyHadithSelector.select(date, attempt: attempt);
        final found = await ahadith.getHadithByNumber(
          bookSlug: bookSlug,
          hadithNumber: '$hadithNumber',
        );
        final failure = found.fold((failure) => failure, (_) => null);
        if (failure != null) return Left(failure);
        final hadith = found.getOrElse(() => null);
        if (hadith == null || hadith.arabicHadith.trim().isEmpty) continue;
        final model = HadithHiveModel.fromEntity(hadith, 0, bookSlug);
        try {
          await local.put(key, model);
        } on FileSystemException catch (_) {}
        return Right(_dressed(model));
      }
      return const Left(UnknownFailure('No daily hadith could be resolved.'));
    } catch (e) {
      return Left(Failure.fromException(e));
    }
  }

  ({Hadith hadith, String bookSlug}) _dressed(HadithHiveModel model) => (
    hadith: model.toEntity().copyWith(
      chapter: catalog.book(model.bookSlug)?.kitab(model.chapterId)?.chapter,
    ),
    bookSlug: model.bookSlug,
  );
}
