import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/saved_hadith.dart';
import '../repositories/hadith_bookmark_repository.dart';

class GetHadithBookmarks {
  GetHadithBookmarks(this._repo);
  final HadithBookmarkRepository _repo;

  Future<Either<Failure, List<SavedHadith>>> call() => _repo.getAll();
}
