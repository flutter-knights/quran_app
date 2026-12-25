import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_bookmark_repository.dart';

class DeleteHadithBooks {
  DeleteHadithBooks(this._repository, this._bookmarks);
  final AhadithRepository _repository;
  final HadithBookmarkRepository _bookmarks;

  Future<Either<Failure, Unit>> one(String bookSlug) =>
      _keepingSaved(() => _repository.deleteBook(bookSlug));

  Future<Either<Failure, Unit>> all() =>
      _keepingSaved(_repository.deleteAllBooks);

  Future<Either<Failure, Unit>> _keepingSaved(
    Future<Either<Failure, Unit>> Function() delete,
  ) async {
    final kept = await _bookmarks.keepLocalTexts();
    return kept.isLeft() ? kept : delete();
  }
}
