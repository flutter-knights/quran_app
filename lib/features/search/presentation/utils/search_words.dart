import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_caption.dart';

int printedLines(AyahIdentifier ayah) =>
    min(15, 2 + quran.getVerse(ayah.surah, ayah.ayah).length ~/ 72);

String surahLine(BuildContext context, int surah) => joined(context, [
  PendingS.of(context).search_surahNumber(surah.toLocalized(context)),
  surahCaption(context, surah),
  onPage(context, quran.getPageNumber(surah, 1)),
]);

String pageLabel(BuildContext context, int page) =>
    PendingS.of(context).mushaf_pageNumber(page.toLocalized(context));

String juzLabel(BuildContext context, int juz) =>
    PendingS.of(context).head_juz(juz.toLocalized(context));

String onPage(BuildContext context, int page) =>
    PendingS.of(context).search_onPage(page.toLocalized(context));

String inJuz(BuildContext context, int juz) =>
    PendingS.of(context).search_inJuz(juz.toLocalized(context));

String surahTitle(BuildContext context, int surah) =>
    PendingS.of(context).mushaf_surahTitle(surahDisplayName(context, surah));

String ayahName(BuildContext context, AyahIdentifier ayah) =>
    '${surahDisplayName(context, ayah.surah)} '
    '${ayah.realAyah.toLocalized(context)}';

String ayahLine(BuildContext context, AyahIdentifier ayah) => joined(context, [
  ayahName(context, ayah),
  onPage(context, quran.getPageNumber(ayah.surah, ayah.realAyah)),
]);

String hadithName(BuildContext context, String bookSlug, String number) {
  final book = hadithBookTitle(context, bookSlug);
  return isIntro(number)
      ? joined(context, [book, hadithLabel(context, number)])
      : '$book '
            '${joined(context, number.split(',').map((part) => digits(context, part.trim())))}';
}

String numberHeading(BuildContext context, NumberPlace place) {
  final s = PendingS.of(context);
  final digits = place.number.toLocalized(context);
  return place.isJuz
      ? s.search_threePlaces(digits)
      : place.isSurah
      ? s.search_twoPlaces(digits)
      : s.search_onePlace(digits);
}

String placeName(BuildContext context, Place place) {
  final s = PendingS.of(context);
  return switch (place) {
    SurahPlace(:final surah) => surahTitle(context, surah),
    SurahsPlace(:final surahs) => Counted.surah.of(context, surahs.length),
    AyahPlace(:final ayah) => ayahLine(context, ayah),
    AyahBeyondPlace(:final surah) => surahLength(context, surah),
    PagePlace(:final page) => pageLabel(context, page),
    JuzPlace(:final juz) => juzLabel(context, juz),
    NumberPlace() => numberHeading(context, place),
    OutOfRangePlace(:final page) => page ? s.search_pageRange : s.search_ranges,
    HadithPlace(:final bookSlug, :final number) => hadithName(
      context,
      bookSlug,
      number,
    ),
  };
}

String surahLength(BuildContext context, int surah) =>
    PendingS.of(context).search_surahHas(
      surahDisplayName(context, surah),
      Counted.ayah.of(context, quran.getVerseCount(surah)),
    );

bool readsArabic(BuildContext context, String query) =>
    hasLetters(query) ? hasArabic(query) : context.isArabic;

String booksPhrase(BuildContext context, int count) =>
    context.isArabic && count == 2
    ? PendingS.of(context).search_twoBooks
    : Counted.book.of(context, count);

String booksDone(BuildContext context, int done, int all) =>
    PendingS.of(context).search_booksDone(
      context.isArabic && done > 0
          ? booksPhrase(context, done)
          : done.toLocalized(context),
      all.toLocalized(context),
    );

String allHadithOf(BuildContext context, int total) {
  final s = PendingS.of(context);
  return total < 4 || total > 10
      ? s.search_allMany(Counted.hadith.of(context, total))
      : s.search_allFew(s.search_fewWords.split(' ')[total - 4]);
}
