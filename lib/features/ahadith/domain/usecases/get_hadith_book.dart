import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_catalog_repository.dart';

class GetHadithBook {
  GetHadithBook(this._repository);
  final HadithCatalogRepository _repository;

  HadithBook? call(String bookSlug) => _repository.book(bookSlug);
}
