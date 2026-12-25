import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';

abstract class AhadithRepository {
  Map<String, Hadith> localTexts(String bookSlug, Iterable<String> numbers);

  bool hasTexts(String bookSlug);

  bool hasWholeBook(String bookSlug);

  Future<Either<Failure, Map<String, Hadith>>> getTexts(
    String bookSlug,
    List<HadithEntry> entries,
  );

  Future<Either<Failure, Hadith?>> getHadithByNumber({
    required String bookSlug,
    required String hadithNumber,
  });

  Stream<Either<Failure, DownloadProgress>> downloadBook(String bookSlug);

  Future<Either<Failure, List<HadithBookSpace>>> booksSpace();

  Future<Either<Failure, Unit>> deleteBook(String bookSlug);

  Future<Either<Failure, Unit>> deleteAllBooks();

  Future<bool> isSourceReachable();
}
