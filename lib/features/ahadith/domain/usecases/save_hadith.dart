import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/hadith.dart';
import '../entities/hadith_bookmark.dart';
import '../repositories/hadith_bookmark_repository.dart';

class SaveHadith {
  SaveHadith(this._repo);
  final HadithBookmarkRepository _repo;

  Future<Either<Failure, Unit>> call(
    HadithBookmark bookmark, {
    Hadith? hadith,
    int? at,
  }) => _repo.save(bookmark, hadith: hadith, at: at);

  Future<Either<Failure, Unit>> text(HadithBookmark bookmark, Hadith hadith) =>
      _repo.keepText(bookmark, hadith);
}
