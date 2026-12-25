import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_catalog_repository.dart';

class GetHadithBooks {
  GetHadithBooks(this._repository);
  final HadithCatalogRepository _repository;

  List<HadithBook> call() => _repository.books;
}
