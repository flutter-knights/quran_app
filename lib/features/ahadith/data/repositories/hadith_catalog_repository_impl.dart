import 'package:quran_app/features/ahadith/data/models/hadith_book_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_catalog_repository.dart';

class HadithCatalogRepositoryImpl implements HadithCatalogRepository {
  HadithCatalogRepositoryImpl({
    required Map<String, dynamic> index,
    required Map<String, dynamic> chapters,
  }) : _books = {
         for (final slug in hadithBookSlugs)
           slug: HadithBookModel.fromJson(
             slug,
             index: index[slug] as Map<String, dynamic>,
             chapters: chapters[slug] as List<dynamic>,
           ),
       };

  final Map<String, HadithBook> _books;

  @override
  late final List<HadithBook> books = [..._books.values];

  @override
  HadithBook? book(String bookSlug) => _books[bookSlug];
}
