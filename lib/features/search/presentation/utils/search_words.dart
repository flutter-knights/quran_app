import 'package:flutter/widgets.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_caption.dart';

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

String hadithName(BuildContext context, String bookSlug, String number) =>
    '${hadithBookTitle(context, bookSlug)} '
    '${joined(context, number.split(',').map((part) => digits(context, part.trim())))}';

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
