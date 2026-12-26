import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';

class LoadHadithTexts {
  LoadHadithTexts(this._repository);
  final AhadithRepository _repository;

  Future<Either<Failure, Map<String, Hadith>>> call(
    String bookSlug,
    List<HadithEntry> entries,
  ) => _repository.getTexts(bookSlug, entries);
}
