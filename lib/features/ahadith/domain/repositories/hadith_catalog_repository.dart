import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';

abstract class HadithCatalogRepository {
  List<HadithBook> get books;
  HadithBook? book(String bookSlug);
}
