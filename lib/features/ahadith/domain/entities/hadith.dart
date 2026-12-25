import 'package:quran_app/features/ahadith/domain/entities/chapter.dart';

enum HadithStatus {
  sahih,
  hasan,
  daeef;

  static HadithStatus? parse(Object? value) {
    final name = value?.toString().toLowerCase().replaceAll(_marks, '');
    for (final status in values) {
      if (status.name == name) return status;
    }
    return null;
  }

  static final _marks = RegExp("[`'\u2018\u2019\\s]");
}

class Hadith {
  final String hadithNumber;
  final String englishHadith;
  final String arabicHadith;
  final String englishNarrator;
  final String englishHeader;
  final String arabicHeader;
  final HadithStatus? status;
  final int chapterId;
  final Chapter? chapter;

  const Hadith({
    required this.englishHadith,
    required this.arabicHadith,
    required this.englishNarrator,
    required this.chapterId,
    required this.englishHeader,
    required this.arabicHeader,
    required this.hadithNumber,
    this.status,
    this.chapter,
  });

  Hadith copyWith({Chapter? chapter}) => Hadith(
    englishHadith: englishHadith,
    arabicHadith: arabicHadith,
    englishNarrator: englishNarrator,
    chapterId: chapterId,
    status: status,
    arabicHeader: arabicHeader,
    englishHeader: englishHeader,
    chapter: chapter ?? this.chapter,
    hadithNumber: hadithNumber,
  );
}
