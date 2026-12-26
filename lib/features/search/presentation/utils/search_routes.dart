import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';

typedef MatchingAyatArgs = ({String query, List<AyahIdentifier> ayat});
typedef MatchingHadithArgs = ({String query, String? bookSlug});

void openAyah(BuildContext context, AyahIdentifier ayah) =>
    context.push(AppRouter.mushafPath, extra: MushafArgs.focus(ayah));

void openPage(BuildContext context, int page, {int? surah}) => context.push(
  AppRouter.mushafPath,
  extra: MushafArgs(page: page, openedSurah: surah, origin: MushafOrigin.jump),
);

void openSurah(BuildContext context, int surah) =>
    openPage(context, quran.getPageNumber(surah, 1), surah: surah);

void openHadith(BuildContext context, String bookSlug, String number) =>
    context.push(
      AppRouter.hadithPath,
      extra: HadithArgs(bookSlug: bookSlug, number: number),
    );

VoidCallback? opens(BuildContext context, Place? place) => switch (place) {
  SurahPlace(:final surah) ||
  AyahBeyondPlace(:final surah) => () => openSurah(context, surah),
  AyahPlace(:final ayah) => () => openAyah(context, ayah),
  PagePlace(:final page) => () => openPage(context, page),
  JuzPlace(:final juz) => () => openAyah(
    context,
    MushafIndex.juzStart(juz).start,
  ),
  HadithPlace(:final bookSlug, :final number) => () => openHadith(
    context,
    bookSlug,
    number,
  ),
  SurahsPlace() || NumberPlace() || OutOfRangePlace() || null => null,
};

AyahIdentifier firstAyahOn(int page) => RangeDraft.pageEnds(page).$1;
