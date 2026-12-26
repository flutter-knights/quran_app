import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/hadith.dart';
import '../entities/hadith_bookmark.dart';
import '../entities/saved_hadith.dart';

abstract class HadithBookmarkRepository {
  Future<Either<Failure, List<SavedHadith>>> getAll();
  Future<Either<Failure, Unit>> keepLocalTexts();
  Future<Either<Failure, Unit>> save(
    HadithBookmark bookmark, {
    Hadith? hadith,
    int? at,
  });
  Future<Either<Failure, int>> remove(HadithBookmark bookmark);
  Future<Either<Failure, Unit>> keepText(
    HadithBookmark bookmark,
    Hadith hadith,
  );
}
