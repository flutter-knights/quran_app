import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

class HadithModel extends Hadith {
  const HadithModel({
    required super.englishHadith,
    required super.arabicHadith,
    required super.englishNarrator,
    required super.hadithNumber,
    required super.englishHeader,
    required super.arabicHeader,
    required super.chapterId,
    super.status,
    super.chapter,
  });

  factory HadithModel.fromJson(Map<String, dynamic> json) => HadithModel(
    hadithNumber: '${json['hadithNumber'] ?? ''}',
    englishHadith: json['hadithEnglish'] ?? '',
    arabicHadith: json['hadithArabic'] ?? '',
    englishHeader: json['headingEnglish'] ?? '',
    arabicHeader: json['headingArabic'] ?? '',
    englishNarrator: json['englishNarrator'] ?? '',
    chapterId: json['chapter']?['id'] ?? 0,
    status: HadithStatus.parse(json['status']),
  );
}
