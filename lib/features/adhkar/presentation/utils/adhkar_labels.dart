import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/helper functions/numeral_helpers.dart';
import '../../../../core/localization/counted.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/prayer/prayer_wording.dart';
import '../../../../core/utils/uthmani_text.dart';
import '../../../../generated/l10n.dart';
import '../../../ahadith/presentation/utils/hadith_names.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/adhkar_category.dart';
import '../../domain/entities/dhikr.dart';

String timesInWords(BuildContext context, int count) {
  final s = PendingS.of(context);
  return switch (count) {
    1 => s.adhkar_times_1,
    3 => s.adhkar_inWords3,
    7 => s.adhkar_inWords7,
    33 => s.adhkar_inWords33,
    34 => s.adhkar_inWords34,
    100 => s.adhkar_inWords100,
    _ => Counted.time.of(context, count),
  };
}

String timesLabel(BuildContext context, int count) => count == 1
    ? PendingS.of(context).adhkar_times_1
    : Counted.time.of(context, count);

String repeatsLabel(BuildContext context, int count) => context.isArabic
    ? timesLabel(context, count)
    : timesInWords(context, count);

String itemsLabel(BuildContext context, AdhkarCategory category) =>
    (category.id.isSet ? Counted.dhikr : Counted.dua).of(
      context,
      category.items.length,
    );

String positionLabel(BuildContext context, int position, int total) =>
    PendingS.of(context).common_position(
      position.toLocalized(context),
      total.toLocalized(context),
    );

String placeLabel(
  BuildContext context,
  AdhkarCategoryId id,
  int position,
  int total,
) {
  final s = PendingS.of(context);
  final place = id.isSet ? s.adhkar_dhikrPlace : s.adhkar_duaPlace;
  return place(position.toLocalized(context), total.toLocalized(context));
}

String leftLabel(BuildContext context, int count) {
  final s = PendingS.of(context);
  return switch (count) {
    1 => s.adhkar_oneLeft,
    2 => s.adhkar_twoLeft,
    _ => s.adhkar_someLeft(Counted.dhikr.of(context, count)),
  };
}

String spokenList(BuildContext context, List<String> parts) =>
    parts.join(context.isArabic ? '، ' : ', ');

PrayerWording prayerWording(BuildContext context) => PrayerWording.of(
  context,
  use24Hour: context.select(
    (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
  ),
);

String hadithLabel(BuildContext context, HadithRef ref) =>
    '${hadithBookTitle(context, ref.bookSlug)} '
    '${ref.number.toLocalized(context)}';

String passageLabel(BuildContext context, List<DhikrVerse> passage) {
  final DhikrVerse(:surah, :ayah) = passage.first;
  final name = surahDisplayName(context, surah);
  if (passage.length == quran.getVerseCount(surah)) {
    return PendingS.of(context).mushaf_surahTitle(name);
  }
  if (passage.length == 1) {
    return S.of(context).ayah_label(name, ayah.toLocalized(context));
  }
  return PendingS.of(context).ayah_range_label(
    name,
    ayah.toLocalized(context),
    passage.last.ayah.toLocalized(context),
  );
}

String quranLabel(BuildContext context, Dhikr dhikr) => spokenList(context, [
  for (final passage in dhikr.passages) passageLabel(context, passage),
  if (dhikr.passages case [
    final passage,
  ] when passage.length == quran.getVerseCount(passage.first.surah))
    Counted.ayah.of(context, passage.length),
]);

String sourceLabel(BuildContext context, Dhikr dhikr) => switch (dhikr.source) {
  final source? => hadithLabel(context, source),
  null => passageLabel(context, dhikr.passages.first),
};

Future<String> dhikrShareText(BuildContext context, Dhikr dhikr) async {
  final times = dhikr.count > 1
      ? '(${timesInWords(context, dhikr.count)})'
      : null;
  final places = [
    for (final passage in dhikr.passages) passageLabel(context, passage),
    if (dhikr.source case final source?) hadithLabel(context, source),
  ].join('\n');
  final words = dhikr.text ?? _passagesText(dhikr, await loadUthmaniText());
  return [words, ?times, places].join('\n\n');
}

String _passagesText(Dhikr dhikr, VerseText textOf) => [
  for (final (index, passage) in dhikr.passages.indexed)
    _passageText(passage, textOf, skip: index == 0 ? dhikr.skip : 0),
].join('\n');

String _passageText(
  List<DhikrVerse> passage,
  VerseText textOf, {
  required int skip,
}) {
  final text = [
    for (final (index, verse) in passage.indexed) ...[
      _withoutNarration(
        textOf(verse.surah, verse.ayah),
        verse,
        skip: index == 0 ? skip : 0,
      ),
      if (passage.length > 1) '(${'${verse.ayah}'.toIndicNumerals('ar')})',
    ],
  ].join(' ');
  return '﴿$text﴾';
}

final _letter = RegExp('[\u0621-\u064A]');

String _withoutNarration(
  String uthmani,
  DhikrVerse verse, {
  required int skip,
}) {
  if (skip == 0) return uthmani;
  final words = uthmani.split(' ');
  var left = verse.text.split(' ').skip(skip).where(_letter.hasMatch).length;
  var start = words.length;
  while (left > 0) {
    if (_letter.hasMatch(words[--start])) left--;
  }
  return words.skip(start).join(' ');
}
