import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_matches.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_search_repository.dart';

class SearchHadithBook {
  SearchHadithBook(this._repository);
  final AhadithSearchRepository _repository;

  Future<Either<Failure, HadithMatches>> call({
    required String bookSlug,
    required String query,
    HadithStatus? grade,
    int? kitabId,
    int page = 1,
    bool wholeWord = false,
  }) => _repository.searchBook(
    bookSlug: bookSlug,
    query: query,
    grade: grade,
    kitabId: kitabId,
    page: page,
    wholeWord: wholeWord,
  );

  void dispose() => _repository.dispose();
}
