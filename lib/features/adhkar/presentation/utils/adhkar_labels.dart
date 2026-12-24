import 'package:flutter/widgets.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/helper functions/numeral_helpers.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../generated/l10n.dart';
import '../../../ahadith/presentation/pages/widgets/books_list_view.dart';
import '../../domain/entities/dhikr.dart';

String timesInWords(BuildContext context, int count) {
  final s = PendingS.of(context);
  return switch (count) {
    1 => s.adhkar_times_1,
    3 => s.adhkar_times_3,
    7 => s.adhkar_times_7,
    33 => s.adhkar_times_33,
    34 => s.adhkar_times_34,
    100 => s.adhkar_times_100,
    _ => s.adhkar_times(count.toLocalized(context)),
  };
}

String positionLabel(BuildContext context, int position, int total) =>
    PendingS.of(context).adhkar_position(
      position.toLocalized(context),
      total.toLocalized(context),
    );

String spokenList(BuildContext context, List<String> parts) =>
    parts.join(context.isArabic ? '، ' : ', ');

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

String sourceLabel(BuildContext context, Dhikr dhikr) => switch (dhikr.source) {
  final source? => hadithLabel(context, source),
  null => passageLabel(context, dhikr.passages.first),
};

String dhikrShareText(BuildContext context, Dhikr dhikr) => [
  dhikr.text ?? _passagesText(dhikr),
  if (dhikr.count > 1) '(${timesInWords(context, dhikr.count)})',
  [
    for (final passage in dhikr.passages) passageLabel(context, passage),
    if (dhikr.source case final source?) hadithLabel(context, source),
  ].join('\n'),
].join('\n\n');

String _passagesText(Dhikr dhikr) => [
  for (final (index, passage) in dhikr.passages.indexed)
    _passageText(passage, skip: index == 0 ? dhikr.skip : 0),
].join('\n');

String _passageText(List<DhikrVerse> passage, {required int skip}) {
  final text = [
    for (final verse in passage) ...[
      verse.text,
      if (passage.length > 1) '(${'${verse.ayah}'.toIndicNumerals('ar')})',
    ],
  ].join(' ');
  return '﴿${text.split(' ').skip(skip).join(' ')}﴾';
}
