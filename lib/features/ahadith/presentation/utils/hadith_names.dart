import 'package:flutter/widgets.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/services/kitab_search.dart';
import 'package:quran_app/generated/l10n.dart';

const _marks = '[\u064B-\u0652\u0670]*';
final _kitabWord = RegExp('^[كک]$_marksت$_marksا$_marksب$_marks\\s+');
final _between = RegExp(r'\s*,\s*');
final _bookWord = RegExp(r'\b(Book|Chapter)');

String hadithBookTitle(BuildContext context, String slug) {
  final s = S.of(context);
  return switch (slug) {
    'sahih-bukhari' => s.sahih_bukhari,
    'sahih-muslim' => s.sahih_muslim,
    'al-tirmidhi' => s.al_tirmidhi,
    'abu-dawood' => s.abu_dawood,
    'ibn-e-majah' => s.ibn_e_majah,
    'sunan-nasai' => s.sunan_nasai,
    'mishkat' => s.mishkat,
    _ => slug,
  };
}

String _arabicName(Kitab kitab) =>
    kitab.chapter.chapterArabic.trim().replaceFirst(_kitabWord, '');

String kitabName(BuildContext context, Kitab kitab) =>
    context.isArabic ? _arabicName(kitab) : kitab.chapter.chapterEnglish.trim();

String kitabLabel(BuildContext context, Kitab kitab) {
  final name = kitabName(context, kitab);
  final arabic = foldName(_arabicName(kitab));
  return arabic.startsWith('ابواب') ||
          arabic.startsWith('مقدم') ||
          name.contains(_bookWord)
      ? name
      : PendingS.of(context).hadith_kitabNamed(name);
}

String digits(BuildContext context, Object number) =>
    '$number'.toLocalized(context);

String percent(BuildContext context, int value) =>
    PendingS.of(context).hadith_percent(digits(context, value));

String firstNumber(BuildContext context, String number) =>
    digits(context, number.split(',').first.trim());

String _listed(BuildContext context, String number) => digits(
  context,
  number.split(_between).join(context.isArabic ? '، ' : ', '),
);

bool isIntro(String number) => number.trim() == '0';

String hadithLabel(BuildContext context, String number) {
  final s = PendingS.of(context);
  if (isIntro(number)) return s.hadith_intro;
  final listed = _listed(context, number);
  return number.contains(',') ? s.hadith_several(listed) : s.hadith_one(listed);
}

String hadithInline(BuildContext context, String number) =>
    number.contains(',') || isIntro(number)
    ? hadithLabel(context, number)
    : PendingS.of(context).hadith_oneInline(_listed(context, number));

String hadithInKitab(BuildContext context, String number, Kitab? kitab) =>
    joined(context, [
      if (kitab != null && !isIntro(number)) kitabLabel(context, kitab),
      hadithInline(context, number),
    ]);

String placeLabel(
  BuildContext context, {
  required String bookSlug,
  required String number,
  Kitab? kitab,
}) => joined(context, [
  hadithBookTitle(context, bookSlug),
  hadithInKitab(context, number, kitab),
]);

String sharedHadith(
  BuildContext context, {
  required String bookSlug,
  required Hadith hadith,
  Kitab? kitab,
  String? grade,
}) {
  final place = placeLabel(
    context,
    bookSlug: bookSlug,
    number: hadith.hadithNumber,
    kitab: kitab,
  );
  return '${hadith.arabicHadith.trim()}\n\n'
      '${grade == null ? place : joined(context, [place, grade])}';
}
