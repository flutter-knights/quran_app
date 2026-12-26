import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';

class GetHadithBooksSpace {
  GetHadithBooksSpace(this._repository);
  final AhadithRepository _repository;

  Future<Either<Failure, List<HadithBookSpace>>> call() =>
      _repository.booksSpace();
}
