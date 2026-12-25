import 'package:flutter/widgets.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/generated/l10n.dart';

String surahCaption(BuildContext context, int surah) {
  final s = S.of(context);
  return joined(context, [
    Counted.ayah.of(context, quran.getVerseCount(surah)),
    quran.getPlaceOfRevelation(surah) == 'Makkah' ? s.makkiyya : s.madaniyya,
  ]);
}
