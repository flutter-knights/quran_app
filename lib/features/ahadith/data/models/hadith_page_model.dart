import 'package:quran_app/features/ahadith/data/models/hadith_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';

class HadithPageModel extends HadithPage {
  const HadithPageModel({
    required super.ahadithList,
    required super.currentPage,
    required super.lastPage,
    super.total,
  });

  factory HadithPageModel.fromJson(Map<String, dynamic> json) {
    final page = json['hadiths'];
    return HadithPageModel(
      currentPage: page['current_page'],
      lastPage: page['next_page_url'] == null,
      total: page['total'] ?? 0,
      ahadithList: [
        for (final hadith in page['data']) HadithModel.fromJson(hadith),
      ],
    );
  }
}
