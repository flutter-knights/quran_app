import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';

enum Counted {
  ayah('آية واحدة', 'آيتان', 'آيات', 'آية', 'ayah', 'ayat'),
  surah('سورة واحدة', 'سورتان', 'سور', 'سورة', 'surah', 'surahs'),
  page('صفحة واحدة', 'صفحتان', 'صفحات', 'صفحة', 'page', 'pages'),
  dhikr('ذكر واحد', 'ذكران', 'أذكار', 'ذكرًا', 'dhikr', 'adhkar', 'ذكر'),
  dua('دعاء واحد', 'دعاءان', 'أدعية', 'دعاءً', 'du’a', 'du’as', 'دعاء'),
  hadith('حديث واحد', 'حديثان', 'أحاديث', 'حديثًا', 'hadith', 'hadith', 'حديث'),
  book('كتاب واحد', 'كتابان', 'كتب', 'كتابًا', 'book', 'books', 'كتاب'),
  city('مدينة واحدة', 'مدينتان', 'مدن', 'مدينة', 'city', 'cities'),
  result('نتيجة واحدة', 'نتيجتان', 'نتائج', 'نتيجة', 'result', 'results'),
  time('مرة واحدة', 'مرتان', 'مرات', 'مرة', 'time', 'times'),
  prayer('صلاة واحدة', 'صلاتان', 'صلوات', 'صلاة', 'prayer', 'prayers'),
  day('يوم واحد', 'يومان', 'أيام', 'يومًا', 'day', 'days', 'يوم'),
  minute('دقيقة واحدة', 'دقيقتان', 'دقائق', 'دقيقة', 'minute', 'minutes'),
  second('ثانية واحدة', 'ثانيتان', 'ثوانٍ', 'ثانية', 'second', 'seconds');

  const Counted(
    this._one,
    this._two,
    this._few,
    this._many,
    this._singular,
    this._plural, [
    this._hundreds,
  ]);

  final String _one;
  final String _two;
  final String _few;
  final String _many;
  final String _singular;
  final String _plural;
  final String? _hundreds;

  String of(BuildContext context, int count) =>
      inLanguage(Localizations.localeOf(context).languageCode, count);

  String inLanguage(String language, int count) {
    if (language != 'ar') {
      return '${NumberFormat.decimalPattern('en').format(count)} '
          '${count == 1 ? _singular : _plural}';
    }
    final digits = '$count'.toIndicNumerals('ar');
    if (count == 1) return _one;
    if (count == 2) return _two;
    return switch (count % 100) {
      >= 3 && <= 10 => '$digits $_few',
      >= 11 => '$digits $_many',
      _ => '$digits ${_hundreds ?? _many}',
    };
  }
}
