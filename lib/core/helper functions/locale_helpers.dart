import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper functions/numeral_helpers.dart';

extension LocalizationExtension on Object {
  /// The universal "Arabic Numbers" converter for any object (int, String, etc.)
  String toLocalized(BuildContext context) {
    return toString().toIndicNumerals(
      Localizations.localeOf(context).languageCode,
    );
  }
}

extension ContextLocaleExtension on BuildContext {
  /// Shortcut to check if the app is currently in Arabic
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';

  /// Shortcut to get the language code string
  String get langCode => Localizations.localeOf(this).languageCode;
}

String joined(BuildContext context, Iterable<String?> parts) =>
    parts.nonNulls.join(context.isArabic ? '، ' : ', ');

String surahDisplayName(BuildContext context, int surah) => context.isArabic
    ? quran.getSurahNameArabic(surah)
    : quran.getSurahName(surah);
