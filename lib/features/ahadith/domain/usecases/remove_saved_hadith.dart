import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/hadith_bookmark.dart';
import '../repositories/hadith_bookmark_repository.dart';

class RemoveSavedHadith {
  RemoveSavedHadith(this._repo);
  final HadithBookmarkRepository _repo;

  Future<Either<Failure, int>> call(HadithBookmark bookmark) =>
      _repo.remove(bookmark);
}
