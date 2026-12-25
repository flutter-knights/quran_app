import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_bookmark_repository.dart';

class DeleteHadithBooks {
  DeleteHadithBooks(this._repository, this._bookmarks);
  final AhadithRepository _repository;
  final HadithBookmarkRepository _bookmarks;

  Future<Either<Failure, Unit>> one(String bookSlug) async {
    await _bookmarks.getAll();
    return _repository.deleteBook(bookSlug);
  }

  Future<Either<Failure, Unit>> all() async {
    await _bookmarks.getAll();
    return _repository.deleteAllBooks();
  }
}
