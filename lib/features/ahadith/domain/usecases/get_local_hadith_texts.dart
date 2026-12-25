import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';

class GetLocalHadithTexts {
  GetLocalHadithTexts(this._repository);
  final AhadithRepository _repository;

  Map<String, Hadith> call(String bookSlug, Iterable<String> numbers) =>
      _repository.localTexts(bookSlug, numbers);

  bool anyOf(String bookSlug) => _repository.hasTexts(bookSlug);

  bool allOf(String bookSlug) => _repository.hasWholeBook(bookSlug);
}
