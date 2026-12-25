import 'package:flutter/widgets.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/generated/l10n.dart';

String ayahVerseText(AyahIdentifier ayah) =>
    verseWithoutBasmala(ayah.surah, ayah.ayah);

String ayahLabel(BuildContext context, AyahIdentifier ayah, S s) =>
    s.ayah_label(
      surahDisplayName(context, ayah.surah),
      ayah.ayah.toLocalized(context),
    );

String reelShareLabel(BuildContext context, AyahIdentifier first, int count) =>
    count == 1
    ? ayahLabel(context, first, S.of(context))
    : PendingS.of(context).ayah_range_label(
        surahDisplayName(context, first.surah),
        first.ayah.toLocalized(context),
        (first.ayah + count - 1).toLocalized(context),
      );

String ayahShareText(
  BuildContext context,
  AyahIdentifier ayah, [
  String? verse,
]) =>
    '${verse ?? ayahVerseText(ayah)} — ${ayahLabel(context, ayah, S.of(context))}';

String reelFooter(Reciter reciter, AyahIdentifier first, int count) {
  final s = PendingS.forLanguage('ar');
  String digits(int ayah) => '$ayah'.toIndicNumerals('ar');
  final range = count == 1
      ? s.reader_ayah(digits(first.ayah))
      : s.player_fromAyahTo(digits(first.ayah), digits(first.ayah + count - 1));
  return '${reciter.arabicName}\n${quran.getSurahNameArabic(first.surah)}، $range';
}
