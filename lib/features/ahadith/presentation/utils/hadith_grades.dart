import 'package:flutter/widgets.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';

const showHadithGrades = false;

bool canFilter(HadithBook? book, {required bool grades}) =>
    grades && (book?.grades.length ?? 0) > 1;

String gradeName(BuildContext context, HadithStatus? grade) {
  final s = PendingS.of(context);
  return switch (grade) {
    null => s.hadith_gradeAll,
    HadithStatus.sahih => s.hadith_gradeSahih,
    HadithStatus.hasan => s.hadith_gradeHasan,
    HadithStatus.daeef => s.hadith_gradeDaeef,
  };
}

String countedHadith(BuildContext context, int count, HadithStatus? grade) {
  if (grade == null) return Counted.hadith.of(context, count);
  final name = gradeName(context, grade);
  final language = Localizations.localeOf(context).languageCode;
  if (language != 'ar') return '$count ${name.toLowerCase()} hadith';
  final digits = '$count'.toIndicNumerals(language);
  return switch ((count, count % 100)) {
    (1, _) => 'حديث واحد $name',
    (2, _) => 'حديثان $nameان',
    (_, >= 3 && <= 10) => '$digits أحاديث $nameة',
    (_, >= 11) => '$digits حديثًا $nameًا',
    _ => '$digits حديث $name',
  };
}
