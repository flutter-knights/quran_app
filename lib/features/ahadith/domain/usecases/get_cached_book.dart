import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';

class GetCachedBook {
  GetCachedBook(this._repo);
  final AhadithRepository _repo;

  Future<Either<Failure, List<Hadith>>> call(String bookSlug) =>
      _repo.getCachedBook(bookSlug);
}
